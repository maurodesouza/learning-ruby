# frozen_string_literal: true

module Classes
  module Blocks
    # Class 21: closures.
    #
    # Blocks, procs and lambdas are closures: they remember the local
    # variables around the place where they were created. Unlike Rust (where
    # you choose between borrowing and `move`), Ruby always captures the
    # *variable itself*, by reference, like JS closures do.
    module Closures
      # A class to show the `def` scope gate vs. `define_method`.
      class Greeter
        # A `def` body can't see any outer local, so `greeting` here would
        # have to be a method: calling this raises NameError.
        def broken = greeting
      end

      def self.run
        Utils.header("Capturing variables by reference")

        # The lambda sees the variable, not a copy of its value at creation:
        # changing the variable later is visible inside the lambda...
        x = 1
        read_x = -> { x }
        x = 2
        Utils.assert_equal(2, read_x.call)

        # ...and assigning inside the lambda changes the outer variable.
        bump_x = -> { x += 10 }
        bump_x.call
        Utils.assert_equal(12, x)
        puts "x after bump_x.call = #{x}"

        # This is why a plain block can accumulate into an outer variable.
        total = 0
        [1, 2, 3].each { |n| total += n }
        Utils.assert_equal(6, total)

        # Variables first assigned *inside* a block are local to the block.
        [1].each { inner = :only_here; Utils.assert_equal(:only_here, inner) }
        Utils.assert_equal(nil, defined?(inner))

        Utils.header("Counter factories")

        # Each call to `make_counter` runs a new method invocation with its
        # own `count` local, so each returned lambda closes over a different
        # variable. The state is private: there's no way to reach `count`
        # except through the lambdas.
        first = make_counter
        second = make_counter(start: 100)
        3.times { first[:increment].call }
        second[:increment].call
        Utils.assert_equal(3, first[:value].call)
        Utils.assert_equal(101, second[:value].call)
        puts "first counter = #{first[:value].call}, second counter = #{second[:value].call}"

        # Lambdas created by the *same* call share the same variable.
        first[:reset].call
        Utils.assert_equal(0, first[:value].call)

        # Each iteration of a block gets its own fresh block-local variables,
        # so closures created in a loop don't all see the last value (a
        # classic JS `var` pitfall that Ruby blocks avoid).
        printers = [1, 2, 3].map { |n| -> { n * 10 } }
        Utils.assert_equal([10, 20, 30], printers.map(&:call))

        Utils.header("binding: the captured environment as an object")

        # `binding` returns a Binding: a snapshot handle to the current local
        # scope. Every proc also carries one, and you can read and write the
        # captured variables through it.
        secret = "hidden"
        peek = -> { secret }
        env = peek.binding
        Utils.assert_equal("hidden", env.local_variable_get(:secret))
        env.local_variable_set(:secret, "changed")
        Utils.assert_equal("changed", secret) # the real variable changed
        Utils.assert_equal("changed", peek.call)
        Utils.assert(env.local_variable_defined?(:secret))
        puts "secret after local_variable_set = #{secret.inspect}"

        # Setting a variable that doesn't exist yet only creates it inside the
        # binding, not in the method's real scope.
        env.local_variable_set(:brand_new, 1)
        Utils.assert_equal(1, env.local_variable_get(:brand_new))
        Utils.assert_equal(nil, defined?(brand_new))

        Utils.header("def is a scope gate, define_method is a closure")

        # `def`, `class` and `module` start a brand-new scope: they don't see
        # the locals around them. `define_method` takes a block, so the method
        # body is a closure over the surrounding locals.
        greeting = "Hola"
        Greeter.define_method(:greet) { |name| "#{greeting}, #{name}" }
        Utils.assert_equal("Hola, Ana", Greeter.new.greet("Ana"))

        # The method keeps referencing the variable, not its old value.
        greeting = "Oi"
        Utils.assert_equal("Oi, Ana", Greeter.new.greet("Ana"))
        puts "Greeter#greet via define_method: #{Greeter.new.greet('Ana')}"

        # With `def` the outer local is invisible (see Greeter#broken above):
        # Greeter.new.broken # NameError: undefined local variable or method 'greeting'
        Utils.assert_raises(NameError) { Greeter.new.broken }
      end

      # Returns lambdas that share one private `count` variable.
      def self.make_counter(start: 0)
        count = start
        {
          increment: -> { count += 1 },
          value: -> { count },
          reset: -> { count = 0 }
        }
      end
    end
  end
end
