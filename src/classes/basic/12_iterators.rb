# frozen_string_literal: true

module Classes
  module Basic
    # Class 12: iterators.
    #
    # In Ruby you almost never write index loops. Collections expose methods
    # that take a block (`{ |x| ... }` or `do |x| ... end`), the same idea as
    # Rust's iterator adapters or JS's array methods. Most of them come from
    # the Enumerable module, so they work on arrays, hashes, ranges and more.
    module Iterators
      def self.run
        numbers = [1, 2, 3, 4, 5, 6]

        Utils.header("each and map")

        # `each` runs the block for its side effect and returns the receiver.
        seen = []
        returned = numbers.each { |n| seen << n * 10 }
        Utils.assert_equal([10, 20, 30, 40, 50, 60], seen)
        Utils.assert(returned.equal?(numbers))

        # `map` (alias `collect`) builds a new array from the block's values.
        squares = numbers.map { |n| n * n }
        Utils.assert_equal([1, 4, 9, 16, 25, 36], squares)
        # `&:name` turns a symbol into a block that calls that method.
        Utils.assert_equal(%w[A B], %w[a b].map(&:upcase))
        puts "squares = #{squares.inspect}"

        # Hashes yield [key, value] pairs, which the block can split.
        prices = { apple: 2, pear: 3 }
        Utils.assert_equal(["apple=2", "pear=3"], prices.map { |fruit, price| "#{fruit}=#{price}" })

        Utils.header("Filtering and finding")

        # select (alias filter) keeps, reject drops, find (alias detect)
        # returns the FIRST match or nil (Rust's `find` returns Option).
        Utils.assert_equal([2, 4, 6], numbers.select(&:even?))
        Utils.assert_equal([2, 4, 6], numbers.filter(&:even?))
        Utils.assert_equal([1, 3, 5], numbers.reject(&:even?))
        Utils.assert_equal(4, numbers.find { |n| n > 3 })
        Utils.assert_equal(nil, numbers.detect { |n| n > 100 })

        # partition splits into [matching, not matching] in one pass.
        evens, odds = numbers.partition(&:even?)
        Utils.assert_equal([[2, 4, 6], [1, 3, 5]], [evens, odds])

        # take_while / drop_while stop at the first element that fails.
        Utils.assert_equal([1, 2], numbers.take_while { |n| n < 3 })
        Utils.assert_equal([3, 4, 5, 6], numbers.drop_while { |n| n < 3 })

        # Predicates. count with a block counts matches.
        Utils.assert(numbers.any? { |n| n > 5 })
        Utils.assert(numbers.all?(Integer)) # a pattern argument uses ===
        Utils.assert(numbers.none?(&:negative?))
        Utils.assert_equal(3, numbers.count(&:odd?))

        Utils.header("Reducing")

        # reduce (alias inject) folds the collection into one value. With no
        # initial value the first element is the starting accumulator.
        Utils.assert_equal(21, numbers.reduce { |sum, n| sum + n })
        Utils.assert_equal(21, numbers.reduce(:+)) # a symbol names the operator
        Utils.assert_equal(720, numbers.inject(1) { |product, n| product * n })
        # The initial value matters for empty collections.
        Utils.assert_equal(nil, [].reduce(:+))
        Utils.assert_equal(0, [].reduce(0, :+))
        # For plain addition, `sum` is clearer (and starts at 0).
        Utils.assert_equal(21, numbers.sum)
        Utils.assert_equal(42, numbers.sum { |n| n * 2 })

        Utils.header("Indexes and accumulators")

        # each_with_index yields the element and its index.
        labels = []
        %w[a b].each_with_index { |letter, i| labels << "#{i}:#{letter}" }
        Utils.assert_equal(["0:a", "1:b"], labels)

        # `map` without a block returns an Enumerator, which has with_index
        # (and an optional starting offset).
        Utils.assert_equal(["1.a", "2.b"], %w[a b].map.with_index(1) { |letter, i| "#{i}.#{letter}" })

        # each_with_object passes the same object (here a Hash) every time
        # and returns it: handy for building hashes.
        lengths = %w[ruby rust js].each_with_object({}) { |word, acc| acc[word] = word.length }
        Utils.assert_equal({ "ruby" => 4, "rust" => 4, "js" => 2 }, lengths)

        Utils.header("Numeric iterators")

        # Integers iterate too: no need for `for (i = 0; i < 3; i++)`.
        collected = []
        3.times { |i| collected << i }
        1.upto(3) { |i| collected << i }
        3.downto(1) { |i| collected << i }
        Utils.assert_equal([0, 1, 2, 1, 2, 3, 3, 2, 1], collected)
        Utils.assert_equal([0, 5, 10], 0.step(10, 5).to_a)
        Utils.assert_equal([1, 4, 7, 10], (1..10).step(3).to_a)

        Utils.header("Grouping and sorting")

        words = %w[pear fig apple kiwi fig]
        Utils.assert_equal({ 4 => %w[pear kiwi], 3 => %w[fig fig], 5 => ["apple"] }, words.group_by(&:length))
        # tally counts occurrences, like a Counter in Python.
        Utils.assert_equal({ "pear" => 1, "fig" => 2, "apple" => 1, "kiwi" => 1 }, words.tally)
        # sort_by isn't guaranteed stable, so break ties explicitly: arrays
        # compare element by element, so [length, word] sorts by both.
        Utils.assert_equal(%w[fig fig kiwi pear apple], words.sort_by { |w| [w.length, w] })
        Utils.assert_equal("fig", words.min_by(&:length))
        Utils.assert_equal("apple", words.max_by(&:length))
        puts "tally = #{words.tally.inspect}"

        Utils.header("Combining")

        # flat_map maps then flattens one level.
        Utils.assert_equal([1, 1, 2, 2], [1, 2].flat_map { |n| [n, n] })
        # zip pairs elements by position (missing ones become nil).
        Utils.assert_equal([[1, "a"], [2, "b"], [3, nil]], [1, 2, 3].zip(%w[a b]))

        # Chaining reads top to bottom like a pipeline.
        result = (1..20)
          .select(&:even?)
          .map { |n| n * n }
          .reject { |n| n > 200 }
          .sum
        Utils.assert_equal(4 + 16 + 36 + 64 + 100 + 144 + 196, result)
        puts "sum of even squares <= 200 = #{result}"

        Utils.header("No block? You get an Enumerator")

        # Most iterators called without a block return an Enumerator, a lazy
        # "iterator object" you can chain or step through (more in class 23).
        enumerator = numbers.each
        Utils.assert_equal(Enumerator, enumerator.class)
        Utils.assert_equal(1, enumerator.next)
        Utils.assert_equal(2, enumerator.next)
        Utils.assert_equal([[1, 0], [2, 1]], [1, 2].each.with_index.to_a)
      end
    end
  end
end
