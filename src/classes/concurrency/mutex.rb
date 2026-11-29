# frozen_string_literal: true

require "monitor"

module Classes
  module Concurrency
    # Class 35: Mutex.
    #
    # The GVL (class 34) protects the interpreter's own internals, NOT your
    # data: a thread can be switched out between any two Ruby operations.
    # Rust refuses to compile shared mutation without `Arc<Mutex<T>>`; Ruby
    # lets you write the race, so you must remember to use a Mutex yourself.
    module Mutex
      THREADS = 5
      INCREMENTS = 5

      def self.run
        Utils.header("A race condition on read-modify-write")

        # `counter += 1` is three steps: read counter, add 1, write it back.
        # If another thread runs between the read and the write, both threads
        # write the same value and one increment is lost. In practice the
        # switch rarely happens exactly there, so real races show up "once in
        # a while" (the worst kind of bug). To make it visible every time we
        # widen the window with a tiny sleep, which always lets the others run.
        counter = 0
        workers = THREADS.times.map do
          Thread.new do
            INCREMENTS.times do
              value = counter # read
              sleep(0.001) # another thread runs here...
              counter = value + 1 # ...and this write overwrites its work
            end
          end
        end
        workers.each(&:join)
        expected = THREADS * INCREMENTS
        Utils.assert(counter < expected, "updates should be lost, got #{counter}")
        puts "Without a lock: #{counter} instead of #{expected}"

        Utils.header("Mutex#synchronize fixes it")

        # `synchronize` locks, runs the block and always unlocks (even if the
        # block raises). Only one thread at a time is inside the block, so the
        # read-modify-write becomes atomic. Ruby's mutex is not tied to the
        # data like Rust's `Mutex<T>`: nothing stops code that forgets to lock.
        counter = 0
        lock = Thread::Mutex.new # full name: this module is itself called Mutex
        workers = THREADS.times.map do
          Thread.new do
            INCREMENTS.times do
              lock.synchronize do
                value = counter
                sleep(0.001) # the same pause, but no one else can get in now
                counter = value + 1
              end
            end
          end
        end
        workers.each(&:join)
        Utils.assert_equal(expected, counter)
        puts "With a Mutex: #{counter}"

        # `synchronize` returns the block's value, handy for reading safely.
        Utils.assert_equal(expected * 2, lock.synchronize { counter * 2 })

        Utils.header("locked?, owned? and try_lock")

        # locked?: is anyone holding it? owned?: is the *current* thread?
        Utils.assert_equal(false, lock.locked?)
        lock.synchronize do
          Utils.assert(lock.locked?)
          Utils.assert(lock.owned?)
          # From another thread it is locked, but not owned by that thread,
          # and `try_lock` returns false immediately instead of blocking.
          Utils.assert_equal([true, false, false], Thread.new { [lock.locked?, lock.owned?, lock.try_lock] }.value)
        end

        # When the mutex is free, try_lock takes it and returns true. Then we
        # must unlock by hand: prefer `synchronize`, which can't forget.
        Utils.assert_equal(true, lock.try_lock)
        Utils.assert(lock.owned?)
        lock.unlock
        Utils.assert_equal(false, lock.locked?)

        # Unlocking a mutex you don't hold is an error too.
        Utils.assert_raises(ThreadError) { lock.unlock }
        puts "try_lock never blocks: true when it got the lock, false otherwise"

        Utils.header("Mutex is not reentrant, Monitor is")

        # Locking a Mutex you already hold would wait for yourself forever, so
        # Ruby detects it and raises ThreadError (Rust's std Mutex would just
        # deadlock or panic). This bites when a locked method calls another
        # locked method on the same object.
        error = Utils.assert_raises(ThreadError) do
          lock.synchronize { lock.synchronize { :never } }
        end
        Utils.assert_equal(false, lock.locked?) # the outer block still unlocked
        puts "Nested synchronize on a Mutex raises #{error.class}"

        # Monitor (stdlib, `require "monitor"`) is a reentrant lock: the owner
        # may enter again, and it is released when the outermost block exits.
        monitor = Monitor.new
        depth = monitor.synchronize { monitor.synchronize { monitor.synchronize { 3 } } }
        Utils.assert_equal(3, depth)
        Utils.assert_equal(false, monitor.mon_locked?)
        puts "Nested synchronize on a Monitor works: depth #{depth}"
      end
    end
  end
end
