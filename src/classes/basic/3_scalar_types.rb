# frozen_string_literal: true

module Classes
  module Basic
    # Class 3: scalar types.
    #
    # Rust has i8..i128, u8..u128, f32/f64, bool and char. Ruby has far fewer
    # types and none of them is a "primitive": every value is an object with
    # methods, even `1`, `true` and `nil`.
    module ScalarTypes
      def self.run
        Utils.header("Everything is an object")

        # You can call methods on literals and ask anything for its class.
        Utils.assert_equal(Integer, 1.class)
        Utils.assert_equal(Float, 1.5.class)
        Utils.assert_equal(NilClass, nil.class)
        Utils.assert(1.methods.include?(:+))
        # `1 + 2` is just sugar for calling the method `+` on 1.
        Utils.assert_equal(3, 1.+(2))
        puts "1 has #{1.methods.size} methods, nil has #{nil.methods.size}"

        Utils.header("Integer: arbitrary precision")

        # There is a single Integer class and it never overflows: it grows
        # into a bignum when needed (Rust would panic in debug or wrap).
        big = 2**100
        Utils.assert_equal(1_267_650_600_228_229_401_496_703_205_376, big)
        Utils.assert_equal(Integer, big.class)
        puts "2**100 = #{big}"

        # Underscores are allowed in literals for readability, and there are
        # hex, octal and binary literals like in Rust.
        Utils.assert_equal(1_000_000, 1000000)
        Utils.assert_equal(255, 0xff)
        Utils.assert_equal(8, 0o10)
        Utils.assert_equal(5, 0b101)

        Utils.header("Integer division")

        # Integer / Integer is integer division, like Rust (and unlike JS).
        # Careful: Ruby rounds toward negative infinity, Rust toward zero.
        Utils.assert_equal(3, 7 / 2)
        Utils.assert_equal(-4, -7 / 2)
        Utils.assert_equal(1, -7 % 2) # the sign follows the divisor

        # For a real division, make one side a Float or use `fdiv`.
        Utils.assert_equal(3.5, 7 / 2.0)
        Utils.assert_equal(3.5, 7.fdiv(2))

        # `divmod` returns quotient and remainder at once.
        quotient, remainder = 17.divmod(5)
        Utils.assert_equal([3, 2], [quotient, remainder])

        # Dividing an Integer by zero raises; a Float gives Infinity.
        Utils.assert_raises(ZeroDivisionError) { 1 / 0 }
        Utils.assert_equal(Float::INFINITY, 1 / 0.0)

        Utils.header("Float precision")

        # Floats are IEEE 754 doubles (Rust's f64), with the usual surprises.
        Utils.assert(0.1 + 0.2 != 0.3)
        puts "0.1 + 0.2 = #{0.1 + 0.2}"
        Utils.assert((0.1 + 0.2 - 0.3).abs < Float::EPSILON)
        Utils.assert_equal(3.14, 3.14159.round(2))
        Utils.assert_equal(3, 3.99.to_i) # to_i truncates

        Utils.header("Rational and Complex")

        # The `r` suffix makes an exact fraction: no rounding at all.
        third = 1/3r
        Utils.assert_equal(Rational, third.class)
        Utils.assert_equal(1r, third * 3)
        Utils.assert_equal(3/10r, 1/10r + 2/10r) # exact, unlike 0.1 + 0.2

        # The `i` suffix makes a Complex number.
        z = 2 + 3i
        Utils.assert_equal(Complex, z.class)
        Utils.assert_equal(-1, (1i * 1i).real)
        Utils.assert_equal(Complex(-5, 12), z * z)

        Utils.header("Conversions")

        # `Integer()` and `Float()` are strict: junk raises ArgumentError.
        Utils.assert_equal(42, Integer("42"))
        Utils.assert_equal(255, Integer("0xff"))
        Utils.assert_equal(2.5, Float("2.5"))
        Utils.assert_raises(ArgumentError) { Integer("abc") }
        Utils.assert_raises(ArgumentError) { Integer("42abc") }

        # `to_i` / `to_f` are lenient: they parse what they can and give 0 for
        # the rest. Handy, but it silently hides bad input.
        Utils.assert_equal(0, "abc".to_i)
        Utils.assert_equal(42, "42abc".to_i)
        Utils.assert_equal(0.0, "x".to_f)
        Utils.assert_equal("42", 42.to_s)
        Utils.assert_equal("101", 5.to_s(2))

        Utils.header("true, false and nil")

        # Booleans are two singleton objects of two different classes (there
        # is no Boolean class), and nil is the single NilClass instance.
        Utils.assert_equal(TrueClass, true.class)
        Utils.assert_equal(FalseClass, false.class)
        Utils.assert_equal("", nil.to_s)
        Utils.assert_equal([], nil.to_a)
        Utils.assert(nil.nil?)

        Utils.header("Truthiness")

        # Only `nil` and `false` are falsy. Everything else is truthy,
        # including 0, "" and [] (all falsy-ish in JS, `0` and `""` at least).
        falsy = [nil, false].reject { |value| value }
        Utils.assert_equal([nil, false], falsy)

        truthy = [0, "", [], {}, 0.0, "false"].select { |value| value }
        Utils.assert_equal(6, truthy.size)
        zero = 0
        puts "0 is #{zero ? 'truthy' : 'falsy'} in Ruby"

        # So to test for "empty" or "zero" ask explicitly.
        Utils.assert("".empty?)
        Utils.assert(0.zero?)

        # `!!` converts anything to a real boolean.
        Utils.assert_equal(true, !!0)
        Utils.assert_equal(false, !!nil)
      end
    end
  end
end
