# frozen_string_literal: true

module Classes
  module Basic
    # Class 5: arrays.
    #
    # A Ruby Array is closer to Rust's Vec<T> (growable) than to [T; N], and
    # like a JS array it can mix types. It comes with a huge toolbox of
    # methods, most of them borrowed from Enumerable.
    module Arrays
      def self.run
        Utils.header("Creating arrays")

        mixed = [1, "two", :three, nil, [5]]
        Utils.assert_equal(5, mixed.size)

        # %w[] builds an array of strings, %i[] an array of symbols.
        Utils.assert_equal(["a", "b", "c"], %w[a b c])
        Utils.assert_equal([:a, :b], %i[a b])

        # Array.new(size, value) puts THE SAME object in every slot. That's
        # fine for immutable values like 0...
        Utils.assert_equal([0, 0, 0], Array.new(3, 0))

        # ...but a trap with mutable ones: all three rows are one array.
        shared = Array.new(3, [])
        shared[0] << :oops
        Utils.assert_equal([[:oops], [:oops], [:oops]], shared)

        # The block form evaluates the block once per slot: fresh objects.
        fresh = Array.new(3) { [] }
        fresh[0] << :ok
        Utils.assert_equal([[:ok], [], []], fresh)
        Utils.assert_equal([0, 1, 4], Array.new(3) { |i| i * i })

        Utils.header("Indexing and slicing")

        letters = %w[a b c d e]
        Utils.assert_equal("a", letters[0])
        Utils.assert_equal("e", letters[-1]) # negative counts from the end

        # Out of range is not a panic like in Rust, just nil...
        Utils.assert_equal(nil, letters[10])
        # ...use `fetch` when a missing index is a bug.
        Utils.assert_raises(IndexError) { letters.fetch(10) }
        Utils.assert_equal("?", letters.fetch(10, "?"))

        # [start, length] and ranges return sub-arrays (copies).
        Utils.assert_equal(%w[b c], letters[1, 2])
        Utils.assert_equal(%w[b c d e], letters[1..])
        Utils.assert_equal(%w[a b], letters[..1])
        Utils.assert_equal(["a"], letters.first(1))
        Utils.assert_equal("e", letters.last)
        Utils.assert_equal(%w[a b], letters.take(2))
        Utils.assert_equal(%w[d e], letters.drop(3))

        Utils.header("Adding and removing")

        stack = [1, 2]
        stack.push(3)
        stack << 4 # same as push, the idiomatic form
        Utils.assert_equal(4, stack.pop)
        Utils.assert_equal(1, stack.shift) # removes from the front
        stack.unshift(0) # adds to the front
        stack.insert(1, :x)
        Utils.assert_equal([0, :x, 2, 3], stack)

        stack.delete(:x) # by value
        stack.delete_at(0) # by index
        Utils.assert_equal([2, 3], stack)
        puts "stack = #{stack.inspect}"

        Utils.header("Transforming")

        Utils.assert_equal([1, 2], [1, nil, 2, nil].compact)
        Utils.assert_equal([1, 2, 3, 4], [1, [2, [3, [4]]]].flatten)
        Utils.assert_equal([1, 2, [3, [4]]], [1, [2, [3, [4]]]].flatten(1))
        Utils.assert_equal([3, 1, 2], [3, 1, 3, 2, 1].uniq)
        Utils.assert_equal([1, 2, 3], [3, 1, 2].sort)
        Utils.assert_equal([3, 2, 1], [1, 2, 3].reverse)

        numbers = [4, 8, 15, 16, 23, 42]
        Utils.assert(numbers.include?(15))
        Utils.assert_equal(2, numbers.index(15))
        Utils.assert_equal(108, numbers.sum)
        Utils.assert_equal([4, 42], [numbers.min, numbers.max])
        Utils.assert_equal([4, 42], numbers.minmax)

        Utils.header("Bang vs non-bang")

        # `sort` returns a new array; `sort!` changes the receiver in place.
        # The `!` warns you: "this one is the dangerous version".
        original = [3, 1, 2]
        sorted = original.sort
        Utils.assert_equal([3, 1, 2], original)
        Utils.assert_equal([1, 2, 3], sorted)

        original.sort!
        Utils.assert_equal([1, 2, 3], original)

        # Some bang methods return nil when they changed nothing, so don't
        # chain them blindly.
        Utils.assert_equal(nil, [1, 2].uniq!)

        Utils.header("Destructuring and splat")

        # Like Rust's `let [first, rest @ ..] = ...` or JS's `[first, ...rest]`.
        first, *rest = [1, 2, 3]
        Utils.assert_equal(1, first)
        Utils.assert_equal([2, 3], rest)

        *init, tail = [1, 2, 3]
        Utils.assert_equal([[1, 2], 3], [init, tail])

        # Extra variables become nil, extra values are dropped.
        a, b, c = [1, 2]
        Utils.assert_equal([1, 2, nil], [a, b, c])

        # `*` inside a literal spreads an array into it.
        Utils.assert_equal([0, 2, 3, 4], [0, *rest, 4])
        Utils.assert_equal([1, 2, 2, 3], [*init, *rest]) # combine two arrays

        Utils.header("Set operations and zip")

        x = [1, 2, 3, 4]
        y = [3, 4, 5]
        Utils.assert_equal([3, 4], x & y) # intersection
        Utils.assert_equal([1, 2, 3, 4, 5], x | y) # union (no duplicates)
        Utils.assert_equal([1, 2], x - y) # difference
        Utils.assert_equal([1, 2, 3, 4, 3, 4, 5], x + y) # plain concatenation

        # zip pairs elements up, like Rust's Iterator::zip.
        pairs = %w[a b c].zip([1, 2, 3])
        Utils.assert_equal([["a", 1], ["b", 2], ["c", 3]], pairs)
        Utils.assert_equal({ "a" => 1, "b" => 2, "c" => 3 }, pairs.to_h)

        # `sample` and `shuffle` are random, so we only check what's stable.
        pick = numbers.sample
        Utils.assert(numbers.include?(pick))
        Utils.assert_equal(numbers.sort, numbers.shuffle.sort)
      end
    end
  end
end
