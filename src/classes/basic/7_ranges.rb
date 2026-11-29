# frozen_string_literal: true

module Classes
  module Basic
    # Class 7: ranges.
    #
    # A Range is a real object (class Range) holding a start and an end, like
    # Rust's `1..5` / `1..=5`. Careful: the dots mean the OPPOSITE of Rust's:
    # in Ruby two dots include the end and three dots exclude it.
    module Ranges
      def self.run
        Utils.header("Inclusive and exclusive")

        # `..` includes the end (Rust's `..=`), `...` excludes it (Rust's `..`).
        Utils.assert_equal([1, 2, 3, 4, 5], (1..5).to_a)
        Utils.assert_equal([1, 2, 3, 4], (1...5).to_a)
        Utils.assert((1...5).exclude_end?)
        Utils.assert_equal([1, 5], [(1..5).begin, (1..5).end])
        Utils.assert_equal(Range, (1..5).class)

        # A range is lazy: it doesn't build the elements until asked.
        huge = (1..1_000_000_000)
        Utils.assert_equal(1_000_000_000, huge.size)
        Utils.assert_equal(500_000_000_500_000_000, huge.sum) # math, not a loop
        puts "(1..5).to_a = #{(1..5).to_a.inspect}"

        Utils.header("Membership: include?, cover? and ===")

        # For numbers, all three compare against the bounds.
        Utils.assert((1..5).include?(3))
        Utils.assert((1..5).include?(2.5)) # it's between 1 and 5...
        Utils.assert(!(1..5).to_a.include?(2.5)) # ...but not one of the integers
        Utils.assert((1..5) === 5)
        Utils.assert(!((1...5) === 5))

        # For strings they differ: `include?` walks the elements a, b, c, ...
        # while `cover?` (and `===`) only compares with the bounds.
        letters = ("a".."e")
        Utils.assert_equal(%w[a b c d e], letters.to_a)
        Utils.assert(!letters.include?("bb"))
        Utils.assert(letters.cover?("bb")) # "a" <= "bb" <= "e"
        Utils.assert(letters === "bb")

        # cover? also accepts a whole range.
        Utils.assert((1..10).cover?(2..4))

        Utils.header("Endless and beginless ranges")

        # Leave one side out to mean "no limit".
        adults = (18..)
        minors = (..17)
        Utils.assert(adults.include?(99))
        Utils.assert(minors.include?(-3))
        Utils.assert_equal(Float::INFINITY, adults.size)
        Utils.assert_equal([18, 19, 20], adults.first(3))

        # You can iterate forward from a start, but not from "nothing".
        # minors.each { } # TypeError: can't iterate from NilClass
        Utils.assert_raises(TypeError) { minors.each { break } }

        Utils.header("Stepping")

        Utils.assert_equal([0, 5, 10], (0..10).step(5).to_a)
        # `%` is an alias of `step` for ranges.
        Utils.assert_equal([1, 4, 7, 10], ((1..10) % 3).to_a)
        Utils.assert_equal([1, 4, 7, 10], 1.step(10, 3).to_a)
        Utils.assert_equal([5, 4, 3], 5.downto(3).to_a) # (5..3) would be empty
        Utils.assert_equal([], (5..3).to_a)

        # Float ranges have bounds but no "next" element...
        # (1.0..2.0).each { } # TypeError: can't iterate from Float
        Utils.assert_raises(TypeError) { (1.0..2.0).each { break } }
        # ...so iterate them with an explicit step.
        Utils.assert_equal([1.0, 1.5, 2.0], (1.0..2.0).step(0.5).to_a)
        Utils.assert((1.0..2.0).include?(1.234))

        Utils.header("Ranges in case/when")

        # `case` compares with `===`, so a range matches any value it covers.
        Utils.assert_equal("child", age_group(7))
        Utils.assert_equal("teen", age_group(15))
        Utils.assert_equal("adult", age_group(40))
        Utils.assert_equal("invalid", age_group(-1))
        puts "15 is a #{age_group(15)}"

        Utils.header("Ranges as indexes")

        word = "ranges"
        numbers = [10, 20, 30, 40, 50]
        Utils.assert_equal("ran", word[0..2])
        Utils.assert_equal("ges", word[3..])
        Utils.assert_equal([20, 30], numbers[1...3])
        Utils.assert_equal([40, 50], numbers[-2..])
        Utils.assert_equal([10, 20], numbers[..1])

        Utils.header("Useful methods")

        Utils.assert_equal(15, (1..5).sum)
        Utils.assert_equal(5, (1..5).size)
        Utils.assert_equal([1, 5], (1..5).minmax)
        Utils.assert_equal(7, 12.clamp(1..7)) # clamp a value into a range
        Utils.assert_equal([2, 4], (1..5).select(&:even?))
        Utils.assert_equal([1, 4, 9], (1..3).map { |n| n * n })

        Utils.header("Infinite ranges and lazy")

        # (1..Float::INFINITY).map would never finish. `lazy` turns the chain
        # into a pipeline that computes only what `first` asks for, like a Rust
        # iterator adaptor chain.
        multiples = (1..Float::INFINITY).lazy.map { |n| n * 2 }.select { |n| (n % 3).zero? }
        Utils.assert_equal([6, 12, 18], multiples.first(3))
        puts "First even multiples of 3: #{multiples.first(5).inspect}"
      end

      def self.age_group(age)
        case age
        when 0..12 then "child"
        when 13...18 then "teen"
        when 18.. then "adult"
        else "invalid"
        end
      end
    end
  end
end
