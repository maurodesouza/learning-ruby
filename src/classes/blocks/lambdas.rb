# frozen_string_literal: true

module Classes
  module Blocks
    # Class 20: lambdas.
    #
    # A lambda is a Proc that behaves like a method: it checks its arguments
    # strictly and `return` only leaves the lambda itself. It is the closest
    # thing to an arrow function in JS or a closure in Rust.
    module Lambdas
      def self.run
        Utils.header("Creating lambdas")

        # The "stabby lambda" `->(args) { }` is the modern syntax; the
        # `lambda { |args| }` method does the same thing.
        add = ->(a, b) { a + b }
        mul = lambda { |a, b| a * b }
        Utils.assert_equal(Proc, add.class)
        Utils.assert(add.lambda?)
        Utils.assert(mul.lambda?)
        Utils.assert_equal(5, add.call(2, 3))
        Utils.assert_equal(6, mul.(2, 3))
        puts "add.(2, 3) = #{add.(2, 3)}, mul[2, 3] = #{mul[2, 3]}"

        Utils.header("Strict arity")

        # Unlike a proc, a lambda raises ArgumentError on the wrong number of
        # arguments, exactly like calling a method would.
        # add.call(1)       # ArgumentError: wrong number of arguments (given 1, expected 2)
        # add.call(1, 2, 3) # ArgumentError: wrong number of arguments (given 3, expected 2)
        error = Utils.assert_raises(ArgumentError) { add.call(1) }
        Utils.assert_raises(ArgumentError) { add.call(1, 2, 3) }
        puts "add.call(1) raises #{error.class}: #{error.message}"

        # A lambda also does not auto-splat a single array argument.
        Utils.assert_raises(ArgumentError) { add.call([1, 2]) }
        Utils.assert_equal(3, add.call(*[1, 2])) # splat it yourself

        Utils.header("return: lambda vs proc")

        # `return` inside a lambda returns from the lambda, and the code after
        # the call keeps running.
        Utils.assert_equal([:lambda_returned, :after_call], lambda_return)

        # `return` inside a proc returns from the *method where the proc was
        # defined*: the rest of that method is skipped. That's what lets
        # `return` inside an `each` block exit the surrounding method.
        Utils.assert_equal(:proc_returned, proc_return)
        puts "lambda_return => #{lambda_return.inspect}, proc_return => #{proc_return.inspect}"

        # If that method has already finished, the proc has nowhere to return
        # to and calling it raises LocalJumpError.
        orphan = make_orphan_proc
        # orphan.call # LocalJumpError: unexpected return
        Utils.assert_raises(LocalJumpError) { orphan.call }

        # `next` is the safe way to leave early from any block or proc.
        early = proc { |n| next :negative if n.negative?; :positive }
        Utils.assert_equal(:negative, early.call(-1))

        Utils.header("Currying")

        # `curry` turns an n-argument lambda into a chain of 1-argument
        # lambdas. Giving fewer arguments returns a new lambda waiting for the
        # rest (partial application).
        add3 = ->(a, b, c) { a + b + c }
        curried = add3.curry
        Utils.assert_equal(6, curried[1][2][3])
        Utils.assert_equal(6, curried[1, 2][3])
        add_ten = curried[4][6]
        Utils.assert(add_ten.lambda?)
        Utils.assert_equal(15, add_ten[5])
        puts "add3.curry[4][6][5] = #{add_ten[5]}"

        # Handy for building specialized functions from a general one.
        scale = ->(factor, n) { factor * n }.curry
        double = scale[2]
        Utils.assert_equal([2, 4, 6], [1, 2, 3].map(&double))

        Utils.header("Default and keyword arguments")

        # Lambdas accept everything a method signature does: defaults,
        # splats, keywords and even a block.
        greet = ->(name, greeting: "Hello", punct: "!") { "#{greeting}, #{name}#{punct}" }
        Utils.assert_equal("Hello, Ana!", greet.("Ana"))
        Utils.assert_equal("Hi, Bob?", greet.("Bob", greeting: "Hi", punct: "?"))
        # greet.("Ana", lang: :pt) # ArgumentError: unknown keyword: :lang
        Utils.assert_raises(ArgumentError) { greet.("Ana", lang: :pt) }

        power = ->(base, exp = 2) { base**exp }
        Utils.assert_equal(9, power.(3))
        Utils.assert_equal(27, power.(3, 3))
        Utils.assert_equal(-2, power.arity) # one required, one optional

        needs_key = ->(id:) { id }
        Utils.assert_raises(ArgumentError) { needs_key.call } # missing keyword: :id
        Utils.assert_equal(7, needs_key.call(id: 7))
        puts "greet.(\"Bob\", greeting: \"Hi\") = #{greet.('Bob', greeting: 'Hi')}"
      end

      def self.lambda_return
        result = -> { return :lambda_returned }.call
        [result, :after_call]
      end

      def self.proc_return
        proc { return :proc_returned }.call
        :never_reached
      end

      def self.make_orphan_proc
        proc { return :too_late }
      end
    end
  end
end
