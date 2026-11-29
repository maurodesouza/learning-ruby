# frozen_string_literal: true

module Classes
  module Concurrency
    # Class 38: fibers.
    #
    # A Fiber is a block of code that can pause itself and be resumed later,
    # keeping its own stack (a coroutine). Unlike threads, fibers are
    # *cooperative*: one runs only when someone resumes it, and it stops only
    # when it yields. No preemption, so no race conditions between fibers of
    # the same thread. The closest Rust idea is a hand-polled `Future` or a
    # (nightly) coroutine: something that runs a bit, suspends, and continues.
    module Fibers
      def self.run
        Utils.header("resume and Fiber.yield")

        # Creating a fiber does NOT run it. `resume` runs it until the next
        # `Fiber.yield`, and the value given to Fiber.yield becomes the value
        # returned by `resume`.
        steps = []
        fiber = Fiber.new do
          steps << :first
          Fiber.yield 1
          steps << :second
          Fiber.yield 2
          steps << :last
          :done # the block's value is returned by the final resume
        end
        Utils.assert_equal([], steps) # nothing ran yet

        Utils.assert_equal(1, fiber.resume)
        Utils.assert_equal([:first], steps) # paused right at the first yield
        Utils.assert_equal(2, fiber.resume)
        Utils.assert_equal(:done, fiber.resume)
        Utils.assert_equal(%i[first second last], steps)
        puts "Steps run one resume at a time: #{steps.inspect}"

        Utils.header("Passing values both ways")

        # Values also flow INTO the fiber: the arguments of the first resume
        # become the block parameters, and the arguments of each later resume
        # become the return value of the Fiber.yield that is paused.
        accumulator = Fiber.new do |start|
          total = start
          loop do
            amount = Fiber.yield(total) # hand out the total, wait for a number
            total += amount
          end
        end
        Utils.assert_equal(10, accumulator.resume(10))
        Utils.assert_equal(15, accumulator.resume(5))
        Utils.assert_equal(18, accumulator.resume(3))
        puts "Running total after resume(10), resume(5), resume(3): 18"

        Utils.header("A finished fiber can't be resumed")

        # alive? is true until the block returns. Resuming a dead fiber raises
        # FiberError (a fiber is single-use, like a Rust Future after Ready).
        short = Fiber.new { :only_once }
        Utils.assert(short.alive?)
        Utils.assert_equal(:only_once, short.resume)
        Utils.assert_equal(false, short.alive?)
        error = Utils.assert_raises(FiberError) { short.resume }
        puts "Resuming a finished fiber raises #{error.class}"

        # The paused `accumulator` above is still alive: a fiber that never
        # finishes is just garbage collected, it holds no OS thread.
        Utils.assert(accumulator.alive?)

        Utils.header("Fibers as generators")

        # A fiber is a natural lazy generator: it produces the next value
        # only when asked. Here an infinite Fibonacci sequence.
        fibonacci = Fiber.new do
          a, b = 0, 1
          loop do
            Fiber.yield a
            a, b = b, a + b
          end
        end
        first_ten = Array.new(10) { fibonacci.resume }
        Utils.assert_equal([0, 1, 1, 2, 3, 5, 8, 13, 21, 34], first_ten)
        puts "First ten Fibonacci numbers: #{first_ten.inspect}"

        # Ruby already ships this pattern: an Enumerator used with `next` (an
        # *external* iterator) runs its block inside a fiber, pausing at each
        # `yielder << value`. We can prove it: inside the block, the current
        # fiber is not the one that called `next`.
        caller_fiber = Fiber.current
        enumerator = Enumerator.new do |yielder|
          yielder << (Fiber.current == caller_fiber)
          yielder << :second
        end
        Utils.assert_equal(false, enumerator.next) # ran in another fiber
        Utils.assert_equal(:second, enumerator.next)
        Utils.assert_raises(StopIteration) { enumerator.next } # the fiber is done
        # `each`/`to_a` (internal iteration) don't need a fiber at all.
        Utils.assert_equal([true, :second], enumerator.to_a)

        Utils.header("Cooperative vs preemptive")

        # Two fibers interleave exactly where they yield, every single run.
        # Compare with threads (class 34/35), which the VM may switch at any
        # moment: their interleaving can't be predicted, so it must not be
        # relied on. With fibers, the order IS deterministic.
        trace = []
        ping = Fiber.new { 3.times { |i| trace << "ping #{i}"; Fiber.yield } }
        pong = Fiber.new { 3.times { |i| trace << "pong #{i}"; Fiber.yield } }
        3.times do
          ping.resume
          pong.resume
        end
        Utils.assert_equal(["ping 0", "pong 0", "ping 1", "pong 1", "ping 2", "pong 2"], trace)
        puts "Fibers interleave exactly where they yield: #{trace.first(4).join(', ')}..."

        # The flip side: a fiber that never yields (a long computation, or a
        # blocking `sleep`/read) blocks every other fiber of its thread.

        Utils.header("Non-blocking fibers and Fiber.scheduler")

        # Since Ruby 3.0 a thread can install a *fiber scheduler* (an object
        # implementing the Fiber::Scheduler interface: io_wait,
        # kernel_sleep, block, unblock, ...) with `Fiber.set_scheduler`. Then
        # non-blocking fibers (`Fiber.new` creates them by default, and
        # `Fiber.schedule` hands them to the scheduler) don't block the thread
        # on I/O: when one would wait on a socket or a
        # sleep, the scheduler switches to another ready fiber, an event loop
        # just like an async runtime such as Rust's tokio. The `async` gem
        # provides such a scheduler. Without one installed, nothing changes:
        Utils.assert_equal(nil, Fiber.scheduler)
        Utils.assert(Fiber.current.blocking?) # the main fiber is blocking
        Utils.assert_equal(false, Fiber.new {}.blocking?) # new fibers are non-blocking by default
        puts "No scheduler installed: Fiber.scheduler = #{Fiber.scheduler.inspect}"
      end
    end
  end
end
