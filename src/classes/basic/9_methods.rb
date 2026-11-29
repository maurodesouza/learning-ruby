# frozen_string_literal: true

module Classes
  module Basic
    # Class 9: methods.
    #
    # Ruby methods are defined with `def`. There are no type annotations, the
    # last expression is the return value (like a Rust block without `;`), and
    # parentheses are optional both when defining and when calling.
    module Methods
      # The demo methods live in a helper module so they don't clutter the
      # lesson module. `def self.x` defines a method on the module itself.
      module Demo
        # Implicit return: the value of the last expression.
        def self.add(a, b)
          a + b
        end

        # Explicit `return` is used for early exits (guard clauses).
        def self.safe_divide(a, b)
          return nil if b.zero?

          a / b
        end

        # Default values for positional arguments.
        def self.greet(name, greeting = "Hello")
          "#{greeting}, #{name}!"
        end

        # Keyword arguments: `unit:` is required, `precision:` is optional.
        def self.measure(value, unit:, precision: 1)
          "#{value.round(precision)} #{unit}"
        end

        # `*args` collects extra positional arguments into an Array,
        # `**opts` collects extra keyword arguments into a Hash.
        def self.collect(first, *rest, **options)
          [first, rest, options]
        end

        # `&block` captures the block as a Proc object (see the blocks lessons).
        def self.twice(&block)
          [block.call(1), block.call(2)]
        end

        # Multiple return values are really one Array, destructured by the caller.
        def self.min_max(numbers)
          [numbers.min, numbers.max]
        end

        # Naming conventions: `?` returns a boolean...
        def self.adult?(age) = age >= 18

        # ...and `!` marks the "dangerous" version (mutates or raises).
        def self.shout!(text) = text.upcase!

        # Endless methods (Ruby 3.0+) for one-liners.
        def self.square(x) = x * x

        # `...` forwards all arguments (positional, keyword and block) as is.
        def self.forward_to_collect(...) = collect(...)
      end

      def self.run
        Utils.header("Defining and calling")

        Utils.assert_equal(5, Demo.add(2, 3))
        # Parentheses are optional. Idiomatic Ruby keeps them when there are
        # arguments and drops them when there are none.
        result = Demo.add 2, 3
        Utils.assert_equal(5, result)
        Utils.assert_equal(nil, Demo.safe_divide(1, 0))
        Utils.assert_equal(5, Demo.safe_divide(10, 2))

        # Wrong number of arguments raises ArgumentError (at runtime, there is
        # no compiler to catch it).
        # Demo.add(1) # ArgumentError: wrong number of arguments (given 1, expected 2)
        Utils.assert_raises(ArgumentError) { Demo.add(1) }

        Utils.header("Default and keyword arguments")

        Utils.assert_equal("Hello, Ana!", Demo.greet("Ana"))
        Utils.assert_equal("Hi, Ana!", Demo.greet("Ana", "Hi"))

        # Keyword arguments are named at the call site, in any order.
        Utils.assert_equal("3.1 cm", Demo.measure(3.14159, unit: "cm"))
        Utils.assert_equal("3.14 cm", Demo.measure(3.14159, precision: 2, unit: "cm"))
        # A missing required keyword, or an unknown one, is an ArgumentError.
        Utils.assert_raises(ArgumentError) { Demo.measure(1) }
        Utils.assert_raises(ArgumentError) { Demo.measure(1, unit: "m", color: :red) }
        puts Demo.measure(9.876, unit: "kg", precision: 2)

        Utils.header("Splat and double splat")

        Utils.assert_equal([1, [], {}], Demo.collect(1))
        Utils.assert_equal([1, [2, 3], { debug: true }], Demo.collect(1, 2, 3, debug: true))

        # At the call site `*` spreads an array and `**` spreads a hash.
        args = [2, 3]
        opts = { level: 1 }
        Utils.assert_equal([1, [2, 3], { level: 1 }], Demo.collect(1, *args, **opts))

        Utils.header("Blocks and multiple return values")

        Utils.assert_equal([10, 20], Demo.twice { |n| n * 10 })

        smallest, largest = Demo.min_max([3, 9, 1])
        Utils.assert_equal([1, 9], [smallest, largest])

        Utils.header("? and ! conventions")

        Utils.assert_equal(true, Demo.adult?(20))
        text = +"quiet"
        Demo.shout!(text)
        Utils.assert_equal("QUIET", text) # the argument itself was changed

        Utils.header("Endless methods and forwarding")

        Utils.assert_equal(49, Demo.square(7))
        Utils.assert_equal([1, [2], { a: 1 }], Demo.forward_to_collect(1, 2, a: 1))

        Utils.header("The implicit `it` block parameter")

        # Ruby 3.4+: inside a block with no declared parameters, `it` is the
        # first argument, like an anonymous `x => x * 2` in JS.
        Utils.assert_equal([2, 4, 6], [1, 2, 3].map { it * 2 })
        Utils.assert_equal(%w[A B], %w[a b].map { it.upcase })
        # The older numbered parameter `_1` does the same.
        Utils.assert_equal([2, 4, 6], [1, 2, 3].map { _1 * 2 })

        Utils.header("Introspection")

        # Methods are objects too: `method` returns a Method you can inspect.
        Utils.assert_equal(2, Demo.method(:add).arity)
        # A negative arity means "optional arguments": -(required + 1).
        Utils.assert_equal(-2, Demo.method(:greet).arity)
        Utils.assert_equal(
          [[:req, :value], [:keyreq, :unit], [:key, :precision]],
          Demo.method(:measure).parameters,
        )
        Utils.assert_equal(
          [[:req, :first], [:rest, :rest], [:keyrest, :options]],
          Demo.method(:collect).parameters,
        )
        Utils.assert(Demo.respond_to?(:square))
        puts "Demo.square parameters: #{Demo.method(:square).parameters.inspect}"
      end
    end
  end
end
