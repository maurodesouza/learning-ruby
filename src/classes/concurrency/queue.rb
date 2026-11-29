# frozen_string_literal: true

module Classes
  module Concurrency
    # Class 36: Queue.
    #
    # Thread::Queue is a thread-safe FIFO: the Ruby analog of Rust's
    # `std::sync::mpsc` channel. Instead of sharing a variable behind a Mutex,
    # threads *send* values to each other ("share memory by communicating").
    # The locking is done inside the queue, so user code needs no Mutex.
    module Queue
      def self.run
        Utils.header("Producer and consumer")

        # We write `Thread::Queue` (the full name) because this lesson module
        # is itself called Queue, so a bare `Queue` here would mean this module.
        queue = Thread::Queue.new

        # `push` (alias `<<`) never blocks on an unbounded queue, like
        # `tx.send(x)` in Rust. `pop` blocks while the queue is empty, like
        # `rx.recv()`.
        producer = Thread.new do
          3.times { |i| queue << "message #{i}" }
          queue.close # like dropping the Sender: "no more values are coming"
        end

        # After `close`, pop keeps returning the remaining values and then
        # nil instead of blocking forever, so `while (x = queue.pop)` ends
        # exactly like Rust's `for msg in rx`.
        received = []
        consumer = Thread.new do
          while (message = queue.pop)
            received << message
          end
        end
        [producer, consumer].each(&:join)
        # One producer, one consumer: FIFO keeps the order.
        Utils.assert_equal(["message 0", "message 1", "message 2"], received)
        puts "Consumer got: #{received.inspect}"

        Utils.header("Multiple producers")

        # Many threads may push to the same queue (the "mp" in mpsc, without
        # cloning a Sender). Messages from different producers interleave in
        # any order, so we only assert on the sorted result.
        results = Thread::Queue.new
        producers = 3.times.map do |id|
          Thread.new(id) do |n|
            2.times { |j| results << [n, j] }
          end
        end
        producers.each(&:join)
        results.close
        collected = []
        while (item = results.pop)
          collected << item
        end
        Utils.assert_equal([[0, 0], [0, 1], [1, 0], [1, 1], [2, 0], [2, 1]], collected.sort)
        puts "Collected #{collected.size} messages from #{producers.size} producers"

        Utils.header("Closed queues")

        # A closed, empty queue answers nil right away...
        Utils.assert(results.closed?)
        Utils.assert(results.empty?)
        Utils.assert_equal(nil, results.pop)

        # ...and pushing into it raises ClosedQueueError (Rust: `send` returns
        # Err when the receiver is gone). ClosedQueueError is a StopIteration,
        # so a `loop do ... end` around a push simply stops.
        error = Utils.assert_raises(ClosedQueueError) { results << :late }
        Utils.assert(error.is_a?(StopIteration))
        puts "Pushing after close raises #{error.class}"

        # `pop(true)` is the non-blocking version: ThreadError when empty
        # (Rust's `try_recv`).
        Utils.assert_raises(ThreadError) { Thread::Queue.new.pop(true) }

        Utils.header("pop with a timeout")

        # Since Ruby 3.2, `pop(timeout: seconds)` waits at most that long and
        # returns nil, like `recv_timeout` in Rust. Note that nil is also what
        # a closed queue returns, so check `closed?` if you need to tell apart.
        empty = Thread::Queue.new
        Utils.assert_equal(nil, empty.pop(timeout: 0.01))
        empty << 42
        Utils.assert_equal(42, empty.pop(timeout: 0.01))
        puts "pop(timeout: 0.01) on an empty queue gave up and returned nil"

        Utils.header("SizedQueue: backpressure")

        # An unbounded queue lets a fast producer fill memory forever.
        # SizedQueue has a capacity (`max`): `push` blocks while it is full,
        # so the producer is slowed down to the consumer's pace. This is
        # Rust's `mpsc::sync_channel(2)`.
        bounded = Thread::SizedQueue.new(2)
        bounded << :a
        bounded << :b
        Utils.assert_equal(2, bounded.max)
        Utils.assert_equal(2, bounded.size)

        # A full queue makes the next push wait. With a timeout it gives up
        # and returns nil, and the value is not added.
        Utils.assert_equal(nil, bounded.push(:c, timeout: 0.01))
        Utils.assert_equal(2, bounded.size)

        # A blocked producer shows up in `num_waiting` (threads waiting on the
        # queue) until a consumer makes room.
        blocked = Thread.new { bounded.push(:c) }
        Thread.pass until blocked.status == "sleep"
        Utils.assert_equal(1, bounded.num_waiting)
        Utils.assert_equal(:a, bounded.pop) # makes room: the producer wakes up
        blocked.join
        Utils.assert_equal(0, bounded.num_waiting)
        Utils.assert_equal([:b, :c], [bounded.pop, bounded.pop])
        puts "SizedQueue(2) blocked the third push until a pop made room"
      end
    end
  end
end
