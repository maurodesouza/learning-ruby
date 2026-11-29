# frozen_string_literal: true

module Classes
  module Concurrency
    # Class 34: threads.
    #
    # `Thread.new { ... }` starts a native OS thread, just like Rust's
    # `thread::spawn(|| ...)`. The big difference is the GVL (Global VM Lock):
    # in CRuby only one thread runs Ruby code at a time, so threads give you
    # concurrency (overlapping waits) but not parallelism for CPU work.
    module Threads
      def self.run
        Utils.header("Creating and joining threads")

        # Arguments given to Thread.new are passed to the block. This is the
        # safe way to hand data to a thread (like a `move` closure in Rust):
        # the block gets its own parameter instead of reading a variable that
        # the outer code could change later.
        thread = Thread.new(2, 3) { |a, b| a * b }

        # `join` waits for the thread to finish and returns the Thread itself.
        # `value` joins and returns the block's last expression, the analog of
        # `handle.join().unwrap()` in Rust.
        Utils.assert_equal(thread, thread.join)
        Utils.assert_equal(6, thread.value)
        puts "Thread.new(2, 3) { |a, b| a * b }.value = #{thread.value}"

        # Several threads at once: start them all, then collect the values.
        # `map(&:value)` keeps the order of the threads, not the order in
        # which they finished, so the result is deterministic.
        squares = (1..5).map { |n| Thread.new(n) { |i| i * i } }.map(&:value)
        Utils.assert_equal([1, 4, 9, 16, 25], squares)

        Utils.header("Status and alive?")

        # `status` is "run" or "sleep" while alive, false when it finished
        # normally and nil when it died with an exception.
        sleeper = Thread.new { sleep }
        Thread.pass until sleeper.status == "sleep"
        Utils.assert(sleeper.alive?)
        Utils.assert_equal("sleep", sleeper.status)
        sleeper.wakeup # end the `sleep` so the thread finishes
        sleeper.join
        Utils.assert_equal(false, sleeper.alive?)
        Utils.assert_equal(false, sleeper.status)
        puts "A finished thread: alive? = #{sleeper.alive?}, status = #{sleeper.status.inspect}"

        Utils.header("Exceptions are re-raised on join/value")

        # An exception kills only its own thread. It stays stored in the Thread
        # and is re-raised in whoever calls `join` or `value` (Rust returns it
        # as the `Err` of `join()` instead). By default Ruby also prints a
        # report when a thread dies; we silence it for this thread only.
        failing = Thread.new do
          Thread.current.report_on_exception = false
          raise ArgumentError, "bad input"
        end
        error = Utils.assert_raises(ArgumentError) { failing.join }
        Utils.assert_equal(nil, failing.status) # nil: died with an exception
        Utils.assert_raises(ArgumentError) { failing.value } # raised again
        puts "join re-raised: #{error.class}"

        Utils.header("Thread-local variables")

        # `Thread.current[:key]` looks thread-local, but it is actually
        # *fiber*-local: each Fiber (class 38) has its own copy.
        # `thread_variable_get/set` are truly thread-local, shared by every
        # fiber of the thread.
        Thread.current[:request_id] = "main"
        other = Thread.new do
          Thread.current[:request_id] = "worker"
          Thread.current[:request_id]
        end
        Utils.assert_equal("worker", other.value)
        Utils.assert_equal("main", Thread.current[:request_id]) # untouched

        Thread.new do
          Thread.current[:fiber_local] = 1
          Thread.current.thread_variable_set(:thread_local, 1)
          seen = Fiber.new do
            [Thread.current[:fiber_local], Thread.current.thread_variable_get(:thread_local)]
          end.resume
          Utils.assert_equal([nil, 1], seen) # the fiber sees only the thread variable
        end.join
        Thread.current[:request_id] = nil # don't leak state into other lessons
        puts "Inside a fiber: Thread.current[] is nil, thread_variable_get is shared"

        Utils.header("The GVL: I/O overlaps, CPU does not")

        # While a thread waits (sleep, reading a socket, a file, a DB query)
        # it releases the GVL, so other threads run in the meantime. N threads
        # sleeping 0.05s therefore take about 0.05s total, not N * 0.05s.
        count = 5
        nap = 0.05
        started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
        count.times.map { Thread.new { sleep(nap) } }.each(&:join)
        elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
        Utils.assert(elapsed < count * nap * 0.8, "sleeps should overlap, took #{elapsed}")
        puts format("%d threads sleeping %.2fs took %.3fs in total", count, nap, elapsed)

        # CPU-bound work is different: summing numbers never releases the GVL
        # (except for the periodic switch every ~100ms), so 4 threads doing
        # math take about as long as doing it 4 times in a row. They take
        # turns, they don't run at the same time. For real CPU parallelism,
        # use processes (fork) or Ractors (class 39). We don't time it here
        # because timings of CPU work are too machine-dependent to assert.
        sums = 4.times.map { Thread.new { (1..10_000).sum } }.map(&:value)
        Utils.assert_equal([50_005_000] * 4, sums)
      end
    end
  end
end
