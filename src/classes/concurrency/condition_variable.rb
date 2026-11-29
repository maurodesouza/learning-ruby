# frozen_string_literal: true

module Classes
  module Concurrency
    # Class 37: ConditionVariable.
    #
    # A Mutex protects data; a ConditionVariable lets a thread *sleep until
    # that data reaches some state* ("the buffer is not empty", "ready is
    # true") without burning CPU in a polling loop. It is Rust's `Condvar`,
    # and it is always used together with a Mutex.
    #
    # (Full names `Thread::Mutex` / `Thread::ConditionVariable` are used
    # because this lesson module is itself called ConditionVariable, and a
    # sibling lesson module is called Mutex.)
    module ConditionVariable
      def self.run
        Utils.header("Waiting for a ready flag")

        # The pattern, always the same:
        #   waiter:   lock; while !condition; cv.wait(mutex); end; ...; unlock
        #   notifier: lock; change the data; cv.signal / cv.broadcast; unlock
        #
        # `cv.wait(mutex)` atomically unlocks the mutex and sleeps; when woken
        # it locks the mutex again before returning. The check MUST be a loop
        # (`while`/`until`), not an `if`: wakeups can be spurious, and another
        # thread may have changed the data again before we got the lock back.
        # Rust has the same rule (or `Condvar::wait_while`).
        lock = Thread::Mutex.new
        ready_cv = Thread::ConditionVariable.new
        ready = false
        log = []

        workers = 3.times.map do |id|
          Thread.new(id) do |n|
            lock.synchronize do
              ready_cv.wait(lock) until ready
              log << "worker #{n} started"
            end
          end
        end

        # `broadcast` wakes EVERY waiting thread: right for "the state changed
        # for everybody" events like a start flag (Rust: `notify_all`).
        lock.synchronize do
          ready = true
          ready_cv.broadcast
        end
        workers.each(&:join)
        Utils.assert_equal(["worker 0 started", "worker 1 started", "worker 2 started"], log.sort)
        puts "broadcast released #{log.size} workers"

        Utils.header("signal wakes one thread")

        # `signal` wakes at most ONE waiting thread (Rust: `notify_one`). We
        # count "tickets": each signal hands out one ticket, and a waiter only
        # leaves its loop when it can take one. Thanks to the loop, a spurious
        # wakeup just goes back to sleep.
        ticket_cv = Thread::ConditionVariable.new
        tickets = 0
        waiting = 0
        served = 0
        waiters = 3.times.map do
          Thread.new do
            lock.synchronize do
              waiting += 1 # we are about to wait (still holding the lock)
              ticket_cv.wait(lock) while tickets.zero?
              tickets -= 1
              served += 1
            end
          end
        end

        # Once `waiting` is 3 (read under the lock) all three are inside wait.
        Thread.pass until lock.synchronize { waiting } == 3
        lock.synchronize do
          tickets += 1
          ticket_cv.signal
        end
        Thread.pass until lock.synchronize { served } == 1
        sleep(0.01) # give the others a chance to (wrongly) wake up
        Utils.assert_equal(1, lock.synchronize { served })
        Utils.assert_equal(2, waiters.count(&:alive?))
        puts "After one signal: served = 1, still waiting = 2"

        lock.synchronize do
          tickets += 2
          ticket_cv.broadcast
        end
        waiters.each(&:join)
        Utils.assert_equal([3, 0], [served, tickets])

        Utils.header("A bounded buffer")

        # The classic use: a fixed-size buffer with two conditions. Producers
        # wait while it is full, consumers wait while it is empty. This is
        # exactly how Thread::SizedQueue (class 36) works inside.
        capacity = 2
        buffer = []
        not_full = Thread::ConditionVariable.new
        not_empty = Thread::ConditionVariable.new
        biggest = 0

        producer = Thread.new do
          (1..10).each do |item|
            lock.synchronize do
              not_full.wait(lock) while buffer.size >= capacity
              buffer << item
              biggest = [biggest, buffer.size].max
              not_empty.signal
            end
          end
        end
        consumer = Thread.new do
          10.times.map do
            lock.synchronize do
              not_empty.wait(lock) while buffer.empty?
              item = buffer.shift
              not_full.signal
              item
            end
          end
        end
        producer.join
        consumed = consumer.value
        Utils.assert_equal((1..10).to_a, consumed) # one producer, one consumer: FIFO
        Utils.assert(biggest <= capacity, "the buffer never grows past its capacity")
        puts "Consumed #{consumed.inspect}, buffer never held more than #{biggest}"

        Utils.header("wait with a timeout")

        # `wait(mutex, seconds)` gives up after the timeout (Rust:
        # `wait_timeout`). It returns either way, so check the condition again
        # (and the clock, if you need to know whether time ran out).
        done = false
        started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
        deadline = started + 0.02
        lock.synchronize do
          until done
            remaining = deadline - Process.clock_gettime(Process::CLOCK_MONOTONIC)
            break if remaining <= 0 # timed out

            ready_cv.wait(lock, remaining)
          end
        end
        elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
        Utils.assert_equal(false, done) # nobody signalled: we woke because of the timeout
        Utils.assert(elapsed >= 0.02)
        puts format("Nobody signalled, wait returned after %.3fs", elapsed)
      end
    end
  end
end
