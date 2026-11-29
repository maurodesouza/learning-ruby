# frozen_string_literal: true

module Classes
  module Basic
    # Class 10: flow control.
    #
    # Ruby has the usual branches and loops, but with two big differences from
    # JS: almost everything is an *expression* that returns a value (like in
    # Rust), and only `nil` and `false` are falsy (0, "" and [] are truthy!).
    module FlowControl
      def self.run
        Utils.header("if / elsif / else")

        # No parentheses, no braces: the branch ends with `end`.
        # Note the spelling: `elsif`, not `elseif` or `else if`.
        temperature = 25
        feeling =
          if temperature > 30
            "hot"
          elsif temperature > 15
            "nice"
          else
            "cold"
          end
        # `if` is an expression, like in Rust: it returns the last value of
        # the branch that ran, so it can be assigned directly.
        Utils.assert_equal("nice", feeling)
        puts "25 degrees feels #{feeling}"

        # An `if` without a matching branch returns nil.
        nothing = (temperature > 100 ? :boiling : nil)
        Utils.assert_equal(nil, nothing)
        Utils.assert_equal(nil, (:never if temperature > 100))

        # Truthiness: only nil and false are falsy. Coming from JS, this is
        # the trap: 0 and "" are truthy in Ruby.
        zero = 0
        empty = ""
        missing = nil
        Utils.assert_equal(:truthy, (zero ? :truthy : :falsy))
        Utils.assert_equal(:truthy, (empty ? :truthy : :falsy))
        Utils.assert_equal(:falsy, (missing ? :truthy : :falsy))

        Utils.header("unless, modifiers and the ternary")

        # `unless` is `if not`. Use it for simple negative conditions; avoid
        # `unless ... else` because double negatives are hard to read.
        logged_in = false
        greeting = unless logged_in then "please log in" end
        Utils.assert_equal("please log in", greeting)

        # Statement modifiers put the condition after the statement. They
        # read like English and are idiomatic for one-liners / guard clauses.
        log = []
        log << "admin" if logged_in
        log << "guest" unless logged_in
        Utils.assert_equal(["guest"], log)

        # The ternary works exactly like in JS/C.
        age = 20
        Utils.assert_equal("adult", age >= 18 ? "adult" : "minor")

        Utils.header("case / when uses ===")

        # `case` compares with `===` ("case equality"), which each class
        # defines in a useful way: Range#=== checks inclusion, Class#=== checks
        # is_a?, Regexp#=== checks a match and Proc#=== calls the proc.
        Utils.assert(Integer === 5)
        Utils.assert((1..10) === 5)
        Utils.assert(/ab/ === "cab")
        Utils.assert(->(n) { n.even? } === 4)

        describe = lambda do |value|
          case value
          when 0 then "zero"
          when 1..9 then "digit" # also matches 3.5: Range#=== compares, not "is an Integer"
          when ->(n) { n.is_a?(Integer) && n.negative? } then "negative"
          when Integer, Float then "big number" # a comma means "or"
          when /\A\d+\z/ then "numeric string"
          when "a", "e", "i", "o", "u" then "vowel"
          else "something else"
          end
        end
        # `case` is an expression too: the lambda returns its value.
        Utils.assert_equal("zero", describe.(0))
        Utils.assert_equal("digit", describe.(7))
        Utils.assert_equal("negative", describe.(-3))
        Utils.assert_equal("big number", describe.(42))
        Utils.assert_equal("big number", describe.(12.5))
        Utils.assert_equal("digit", describe.(3.5))
        Utils.assert_equal("numeric string", describe.("123"))
        Utils.assert_equal("vowel", describe.("e"))
        Utils.assert_equal("something else", describe.(:sym))
        puts "describe(7) = #{describe.(7)}, describe(\"123\") = #{describe.("123")}"

        # A `case` without a subject works like an if/elsif chain.
        size = case when age < 13 then :child when age < 20 then :teen else :adult end
        Utils.assert_equal(:adult, size)

        Utils.header("while, until and loop")

        # `while` repeats while the condition is truthy, `until` while it is
        # falsy. Both return nil, so they're used for side effects.
        count = 0
        result = while count < 3
          count += 1
        end
        Utils.assert_equal(3, count)
        Utils.assert_equal(nil, result)

        count -= 1 until count.zero?
        Utils.assert_equal(0, count)

        # `loop` is Rust's `loop`: forever until `break`. And, like in Rust,
        # `break value` makes the loop return that value.
        n = 0
        first_square_over_50 = loop do
          n += 1
          break n * n if n * n > 50
        end
        Utils.assert_equal(64, first_square_over_50)
        puts "loop returned #{first_square_over_50} via `break value`"

        # `next` skips to the next iteration (JS `continue`), `break` exits.
        # (`redo` restarts the current iteration without re-checking the
        # condition; it exists but you'll almost never see it.)
        odds = []
        (1..10).each do |i|
          next if i.even?
          break if i > 7

          odds << i
        end
        Utils.assert_equal([1, 3, 5, 7], odds)

        Utils.header("for vs each")

        # `for` exists, but it is really sugar over `each` that does NOT
        # create a new scope: the loop variable leaks out after the loop.
        for leaked in 1..3 do end
        Utils.assert_equal(3, leaked)

        # A block parameter of `each` only lives inside the block. That
        # scoping is why idiomatic Ruby always prefers `each`.
        (1..3).each { |inside| inside }
        Utils.assert_equal(nil, defined?(inside))
        puts "after `for`, the loop variable is still here: leaked = #{leaked}"

        Utils.header("and/or vs &&/||")

        # `&&` and `||` bind tighter than `=`; `and` and `or` bind LOOSER.
        # So `x = true and false` is parsed as `(x = true) and false`.
        strict = true && false
        loose = true and false # a trap: this assigns true, then evaluates `and false`
        Utils.assert_equal(false, strict)
        Utils.assert_equal(true, loose)
        puts "true && false -> #{strict}, but `loose = true and false` leaves loose = #{loose}"
        # `and`/`or` are meant for control flow: `do_this or raise "failed"`.

        # `||` and `&&` return one of their operands, not a boolean (like JS).
        Utils.assert_equal("default", nil || "default")
        Utils.assert_equal(2, 1 && 2)

        Utils.header("Safe navigation and ||=")

        # `&.` calls the method only if the receiver isn't nil (JS `?.`).
        name = nil
        Utils.assert_equal(nil, name&.upcase)
        name = "ruby"
        Utils.assert_equal("RUBY", name&.upcase)

        # `a ||= b` means `a || a = b`: assign only if a is nil or false.
        # Great for defaults and memoization. Beware: it also replaces false.
        cache = nil
        cache ||= "computed"
        cache ||= "never used"
        Utils.assert_equal("computed", cache)
        flag = false
        flag ||= :replaced
        Utils.assert_equal(:replaced, flag)
        puts "cache = #{cache.inspect}, flag = #{flag.inspect}"
      end
    end
  end
end
