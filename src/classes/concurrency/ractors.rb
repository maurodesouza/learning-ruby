# frozen_string_literal: true

module Classes
  module Concurrency
    # Class 39: Ractors.
    #
    # Threads share one GVL, so they never run Ruby code in parallel (class
    # 34). A Ractor ("Ruby actor") has its OWN GVL: several ractors really run
    # at the same time on several cores. The price is isolation: ractors don't
    # share mutable objects, they exchange messages (actor model). It's
    # Rust's rule "shared XOR mutable" enforced at runtime instead of by the
    # borrow checker.
    #
    # NOTE: the first Ractor.new in a process prints to stderr
    #   warning: Ractor API is experimental and may change in future versions of Ruby.
    # We leave it visible on purpose: the API did change in Ruby 4.0
    # (`ri Ractor`): `Ractor.yield` and `Ractor#take` were removed, replaced by
    # Ractor::Port for messaging, `Ractor#value` to get the block's result and
    # `Ractor#join` to wait for it. Everything below uses that 4.0 API.
    module Ractors
      GREETING = "hello" # a frozen literal: shareable, so any ractor may read it
      SCRATCH = +"mutable" # an unfrozen String: only the main ractor may read it

      def self.run
        Utils.header("Ractor.new, value and join")

        # Arguments of Ractor.new are passed to the block, and `value` waits
        # for the end and returns the block's last expression (like a Rust
        # `JoinHandle::join`). The result is *moved* to the caller, so only
        # one ractor may take it.
        doubler = Ractor.new(21) { |n| n * 2 }
        Utils.assert_equal(42, doubler.value)
        puts "Ractor.new(21) { |n| n * 2 }.value = 42"

        # `join` just waits and returns the ractor itself.
        waiter = Ractor.new { :finished }
        Utils.assert_equal(waiter, waiter.join)

        # Shareable constants (frozen) are visible inside ractors.
        Utils.assert_equal("hello from a ractor", Ractor.new { "#{GREETING} from a ractor" }.value)

        Utils.header("Isolation: no outer variables")

        # The block may NOT capture local variables of the outer scope (they
        # could be mutated from two cores at once). Ruby checks this right at
        # Ractor.new, which raises ArgumentError before the ractor starts. The
        # fix is to pass the value as an argument, the Ractor version of
        # Rust's `move` closure.
        outer = [1, 2, 3]
        Utils.assert_raises(ArgumentError) { Ractor.new { outer.sum } }
        Utils.assert_equal(6, Ractor.new(outer) { |list| list.sum }.value)

        # Unshareable arguments are deep-COPIED into the ractor: it works on
        # its own clone, so the original is never touched.
        names = [+"ana", +"bob"]
        upcased = Ractor.new(names) { |list| list.each(&:upcase!) }.value
        Utils.assert_equal(%w[ANA BOB], upcased)
        Utils.assert_equal(%w[ana bob], names) # our copy is unchanged
        puts "The ractor changed its copy #{upcased.inspect}, ours is still #{names.inspect}"

        # Reading an unshareable constant from another ractor fails with
        # Ractor::IsolationError (in Ruby 4.0; `ri Ractor` still says
        # NameError, which was the older behavior). The error inside the
        # ractor reaches us wrapped in Ractor::RemoteError; `cause` holds the
        # original exception.
        reader = Ractor.new do
          Thread.current.report_on_exception = false # no stderr report for this demo
          SCRATCH.size
        end
        remote = Utils.assert_raises(Ractor::RemoteError) { reader.value }
        Utils.assert(remote.cause.is_a?(Ractor::IsolationError))
        puts "Reading an unshareable constant: #{remote.class} caused by #{remote.cause.class}"

        Utils.header("Shareable objects")

        # Shareable = safe to use from many ractors at once: immutable values
        # (numbers, symbols, nil, true), frozen strings, classes and modules,
        # and deeply frozen structures. Shareable objects are passed by
        # reference, no copy.
        Utils.assert(Ractor.shareable?(42))
        Utils.assert(Ractor.shareable?("frozen literal")) # thanks to the magic comment
        Utils.assert_equal(false, Ractor.shareable?(+"unfrozen"))
        Utils.assert_equal(false, Ractor.shareable?([+"inner"].freeze)) # frozen, but not deeply

        # make_shareable deep-freezes the whole structure (like making it
        # immutable before putting it in a Rust `Arc`).
        config = { hosts: [+"a.local", +"b.local"], port: 80 }
        Ractor.make_shareable(config)
        Utils.assert(Ractor.shareable?(config))
        Utils.assert(config[:hosts].frozen? && config[:hosts][0].frozen?)

        # Some objects can never be shared, e.g. a proc that captures locals.
        Utils.assert_raises(Ractor::IsolationError) { Ractor.make_shareable(proc { outer }) }
        puts "make_shareable deep-froze the config: #{config.inspect}"

        Utils.header("Messages: send and receive")

        # Every ractor has a default inbox. `send` (alias `<<`) drops a
        # message there without blocking; `Ractor.receive` inside the ractor
        # blocks until one arrives. Like a Rust channel, but per ractor.
        echo = Ractor.new do
          first = Ractor.receive
          second = Ractor.receive
          "#{first}-#{second}"
        end
        echo.send("ping")
        echo << "pong"
        Utils.assert_equal("ping-pong", echo.value)

        # `move: true` transfers an unshareable object instead of copying it
        # (Rust's move semantics). Afterwards our reference is unusable.
        buffer = [+"big", +"data"]
        sink = Ractor.new { Ractor.receive.size }
        sink.send(buffer, move: true)
        Utils.assert_equal(2, sink.value)
        Utils.assert_raises(Ractor::MovedError) { buffer.size }
        puts "After send(move: true), touching the object raises Ractor::MovedError"

        Utils.header("Ractor::Port")

        # A Port is a channel whose RECEIVING end belongs to the ractor that
        # created it; any ractor holding it (ports are shareable) can send.
        # Several ractors reporting to one port is an mpsc channel.
        port = Ractor::Port.new
        reporters = 3.times.map do |id|
          Ractor.new(port, id) { |out, n| out << [n, n * n] }
        end
        reports = Array.new(3) { port.receive }
        reporters.each(&:join)
        # Arrival order depends on scheduling: only assert the sorted result.
        Utils.assert_equal([[0, 0], [1, 1], [2, 4]], reports.sort)
        port.close
        Utils.assert_raises(Ractor::ClosedError) { port << :late }
        puts "Port collected #{reports.sort.inspect}"

        Utils.header("A parallel map")

        # CPU-bound work in N ractors runs on N cores, unlike threads. Each
        # ractor computes one item; `value` collects the results in the same
        # order as the inputs. (Lambdas defined inside the block are fine:
        # they live entirely inside that ractor.)
        inputs = [18, 19, 20, 21]
        workers = inputs.map do |n|
          Ractor.new(n) do |k|
            fib = ->(x) { x < 2 ? x : fib.(x - 1) + fib.(x - 2) }
            [k, fib.(k)]
          end
        end
        results = workers.map(&:value)
        Utils.assert_equal([[18, 2584], [19, 4181], [20, 6765], [21, 10_946]], results.sort)
        puts "fib in #{workers.size} ractors: #{results.to_h.inspect}"
      end
    end
  end
end
