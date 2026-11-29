# frozen_string_literal: true

module Classes
  module Blocks
    # Class 23: enumerators.
    #
    # An Enumerator is Ruby's iterator object, the equivalent of a Rust
    # `Iterator` or a JS generator. Most iteration methods return one when you
    # call them without a block, so you can chain, pause or make them lazy.
    module Enumerators
      # An infinite generator of Fibonacci numbers, built once and reused.
      FIBONACCI = Enumerator.new do |yielder|
        a, b = 0, 1
        loop do
          yielder << a
          a, b = b, a + b
        end
      end

      def self.run
        Utils.header("No block? You get an Enumerator")

        # `each`, `map`, `times`, `each_char`... return an Enumerator when
        # called without a block. Nothing runs until you consume it.
        enum = [10, 20, 30].each
        Utils.assert_equal(Enumerator, enum.class)
        Utils.assert_equal(Enumerator, 3.times.class)
        Utils.assert_equal([0, 1, 2], 3.times.to_a)
        Utils.assert_equal(%w[a b], "ab".each_char.to_a)
        puts "[10, 20, 30].each => #{enum.inspect}"

        # `size` can often be known without iterating.
        Utils.assert_equal(3, enum.size)

        Utils.header("External iteration: next, peek, rewind")

        # A block is *internal* iteration (the method drives the loop). With
        # `next` you drive it yourself, one value at a time, like Rust's
        # `iter.next()` - but the end is signaled by StopIteration, not None.
        Utils.assert_equal(10, enum.next)
        Utils.assert_equal(20, enum.peek) # look without consuming
        Utils.assert_equal(20, enum.next)
        Utils.assert_equal(30, enum.next)
        # enum.next # StopIteration: iteration reached an end
        Utils.assert_raises(StopIteration) { enum.next }

        # `loop` rescues StopIteration for you, so it is a clean way to drain
        # an enumerator. `rewind` starts it over.
        enum.rewind
        drained = []
        loop { drained << enum.next }
        Utils.assert_equal([10, 20, 30], drained)
        puts "drained with loop + next: #{drained.inspect}"

        Utils.header("Enumerator.new with a yielder")

        # Enumerator.new takes a block that pushes values into a "yielder"
        # (`<<` or `yielder.yield`). It is a generator function: the block is
        # paused after each value until the next one is requested.
        countdown = Enumerator.new do |yielder|
          yielder << 3
          yielder.yield 2
          yielder << 1
        end
        Utils.assert_equal([3, 2, 1], countdown.to_a)
        Utils.assert_equal([6, 4, 2], countdown.map { |n| n * 2 }) # it's Enumerable

        # Generators can be infinite; just never ask for "all" of it.
        Utils.assert_equal([0, 1, 1, 2, 3, 5, 8], FIBONACCI.first(7))
        Utils.assert_equal([0, 1, 1], FIBONACCI.take(3))
        puts "FIBONACCI.first(10) = #{FIBONACCI.first(10).inspect}"

        Utils.header("Lazy enumerators")

        # Calling `select` on an infinite enumerator would loop forever, since
        # it builds a full array first. `lazy` makes each step process values
        # one by one on demand, like Rust iterator adapters do by default.
        even_squares = (1..Float::INFINITY).lazy.select(&:even?).map { |n| n * n }
        Utils.assert_equal(Enumerator::Lazy, even_squares.class)
        Utils.assert_equal([4, 16, 36], even_squares.first(3))
        puts "first 3 even squares from an infinite range: #{even_squares.first(3).inspect}"

        # Laziness also means less work: only the needed elements run.
        seen = []
        first_big = (1..1_000).lazy.map { |n| seen << n; n * 10 }.select { |n| n > 30 }.first
        Utils.assert_equal(40, first_big)
        Utils.assert_equal([1, 2, 3, 4], seen) # not 1000 calls

        # `take` on a lazy is lazy too; `force`/`to_a` or `first(n)` run it.
        Utils.assert_equal([0, 1, 1, 2], FIBONACCI.lazy.take(4).to_a)

        # `eager` turns a lazy chain back into a normal Enumerator, so the
        # next `map` returns an Array again instead of another Lazy.
        eager = (1..4).lazy.map { |n| n + 1 }.eager
        Utils.assert_equal(Enumerator, eager.class)
        Utils.assert_equal(Array, eager.map { |n| n }.class)

        Utils.header("Chaining enumerators")

        # Because a blockless method returns an Enumerator, you can stack
        # behaviors: `map.with_index` is `map` that also yields the index.
        Utils.assert_equal(%w[0:a 1:b], %w[a b].map.with_index { |s, i| "#{i}:#{s}" })
        # with_index takes a starting offset, handy for human numbering.
        numbered = %w[ana bob].each.with_index(1).map { |name, i| "#{i}. #{name}" }
        Utils.assert_equal(["1. ana", "2. bob"], numbered)
        puts "with_index(1): #{numbered.inspect}"

        pairs = []
        %w[x y].each_with_index { |s, i| pairs << [s, i] }
        Utils.assert_equal([["x", 0], ["y", 1]], pairs)

        # each_slice: consecutive chunks; each_cons: sliding windows.
        Utils.assert_equal([[1, 2], [3, 4], [5]], (1..5).each_slice(2).to_a)
        Utils.assert_equal([[1, 2], [2, 3], [3, 4]], (1..4).each_cons(2).to_a)
        deltas = [3, 7, 12].each_cons(2).map { |a, b| b - a }
        Utils.assert_equal([4, 5], deltas)
        puts "each_slice(2) = #{(1..5).each_slice(2).to_a.inspect}, each_cons(2) deltas = #{deltas.inspect}"
      end
    end
  end
end
