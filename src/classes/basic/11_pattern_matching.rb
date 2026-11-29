# frozen_string_literal: true

module Classes
  module Basic
    # Class 11: pattern matching.
    #
    # `case/in` is Ruby's answer to Rust's `match`: it checks the *shape* of
    # a value (arrays, hashes, classes, ranges...) and binds variables from it
    # at the same time. Unlike `case/when`, a value that matches nothing is an
    # error, so it pushes you towards handling every case, like Rust does.
    module PatternMatching
      # A custom class can take part in pattern matching by defining
      # `deconstruct` (for array patterns) and `deconstruct_keys` (for hash
      # patterns).
      class Point
        attr_reader :x, :y

        def initialize(x, y)
          @x = x
          @y = y
        end

        def deconstruct = [x, y]

        # `keys` is the list of keys the pattern asks for (or nil for
        # `**rest`), so big objects can compute only what is needed.
        def deconstruct_keys(_keys) = { x: x, y: y }
      end

      Pair = Struct.new(:left, :right)
      Money = Data.define(:amount, :currency)

      def self.run
        Utils.header("Values, classes and ranges")

        # Each `in` clause is a pattern checked with ===, like `when`.
        classify = lambda do |value|
          case value
          in 0 then "zero"
          in Integer | Float => n if n.negative? then "negative #{n}"
          in 1..9 then "digit"
          in String then "text"
          in nil then "nothing"
          else "other"
          end
        end
        Utils.assert_equal("zero", classify.(0))
        Utils.assert_equal("negative -2", classify.(-2))
        Utils.assert_equal("digit", classify.(5))
        Utils.assert_equal("text", classify.("hi"))
        Utils.assert_equal("nothing", classify.(nil))
        Utils.assert_equal("other", classify.(100))
        puts "classify(-2) = #{classify.(-2)}"
        # Above: `|` is an alternative, `=> n` binds the matched value to n,
        # and `if ...` is a guard that must also be true.

        # Without `else`, no matching branch raises (Rust would refuse to
        # compile; Ruby raises at runtime).
        Utils.assert_raises(NoMatchingPatternError) do
          case 42
          in String then :never
          end
        end

        Utils.header("Array patterns")

        # An array pattern matches the length and each element. `*rest`
        # collects the remaining elements, like a JS rest element.
        case [1, 2, 3, 4]
        in [first, *rest]
          Utils.assert_equal(1, first)
          Utils.assert_equal([2, 3, 4], rest)
        end

        # Without a splat the length must match exactly. (`value in pattern`
        # is a boolean test, shown in detail below; as a method argument it
        # needs its own parentheses.)
        Utils.assert_equal(false, ([1, 2, 3] in [_, _]))
        Utils.assert_equal(true, ([1, [2, 3]] in [Integer, [_, 3]]))

        # The find pattern `[*, x, *]` searches for an element anywhere.
        case [3, "a", :key, 7]
        in [*, Symbol => found, *post]
          Utils.assert_equal(:key, found)
          Utils.assert_equal([7], post)
        end

        Utils.header("Hash patterns")

        # Hash patterns use symbol keys. Unlike arrays, extra keys are
        # allowed by default, because hashes often carry more data.
        user = { name: "Ana", age: 30, role: :admin }
        case user
        in { name: String => name, age: Integer => age }
          Utils.assert_equal(["Ana", 30], [name, age])
          puts "matched #{name}, #{age}"
        end

        # `key:` alone binds a variable with the same name as the key.
        case user
        in { role:, **rest }
          Utils.assert_equal(:admin, role)
          Utils.assert_equal({ name: "Ana", age: 30 }, rest)
        end

        # `**nil` means "no other keys allowed".
        Utils.assert_equal(false, (user in { name: String, **nil }))
        Utils.assert_equal(true, ({ name: "Bo" } in { name: String, **nil }))

        puts "role = #{role.inspect}, rest = #{rest.inspect}"

        Utils.header("Pin operator ^")

        # A bare name in a pattern always *binds*. To compare against an
        # existing variable's value, pin it with ^ (like Elixir).
        expected = 5
        Utils.assert_equal(true, (5 in ^expected))
        Utils.assert_equal(false, (6 in ^expected))
        # Pins also accept expressions: ^(expected + 1).
        Utils.assert_equal(true, (6 in ^(expected + 1)))
        # A pattern can even reuse a value bound earlier in the same pattern.
        Utils.assert_equal(true, ([2, 2] in [a, ^a]))
        Utils.assert_equal(2, a)

        Utils.header("`in` as boolean and rightward assignment")

        # `value in pattern` returns true/false (and still binds variables).
        Utils.assert(({ status: 200 } in { status: 200..299 }))

        # `value => pattern` destructures or raises: think `let` + unwrap.
        config = { host: "localhost", port: 8080 }
        config => { host:, port: }
        Utils.assert_equal(["localhost", 8080], [host, port])

        # A missing key raises NoMatchingPatternKeyError, a subclass of
        # NoMatchingPatternError. Any other mismatch raises the parent class.
        Utils.assert_raises(NoMatchingPatternKeyError) { config => { user: } }
        Utils.assert(NoMatchingPatternKeyError < NoMatchingPatternError)
        Utils.assert_raises(NoMatchingPatternError) { [1, 2] => [_] }

        Utils.header("Custom classes, Struct and Data")

        # Point defines deconstruct / deconstruct_keys, so both kinds of
        # pattern work. `Point(...)` first checks `Point === value`.
        point = Point.new(1, 2)
        case point
        in Point[x, y] # array style, calls deconstruct
          Utils.assert_equal([1, 2], [x, y])
        end
        Utils.assert_equal(true, (point in Point(x: 1, y: Integer)))
        Utils.assert_equal(false, (point in Point(x: 0)))

        # Patterns nest: a hash whose value is a Point on the y axis.
        shape = { kind: :circle, center: Point.new(0, 7) }
        shape => { center: Point(x: 0, y:) }
        Utils.assert_equal(7, y)

        # Struct and Data define both methods for you.
        Utils.assert_equal(true, (Pair.new(1, 2) in [1, 2]))
        Utils.assert_equal(true, (Pair.new(1, 2) in Pair(left: 1)))
        price = Money.new(amount: 10, currency: "EUR")
        price => Money(amount:, currency: "EUR")
        Utils.assert_equal(10, amount)
        puts "#{price.inspect} matched, amount = #{amount}"
      end
    end
  end
end
