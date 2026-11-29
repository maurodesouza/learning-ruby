# frozen_string_literal: true

module Classes
  module Blocks
    # Class 19: procs.
    #
    # A block is not an object: you can't store it in a variable. A Proc is a
    # block wrapped in an object, so it can be saved, passed around and called
    # later, like a boxed closure (`Box<dyn Fn>`) in Rust or a function value
    # in JS.
    module Procs
      def self.run
        Utils.header("Creating procs")

        # `Proc.new { }` and `proc { }` both turn a block into a Proc object.
        double = Proc.new { |n| n * 2 }
        triple = proc { |n| n * 3 }
        Utils.assert_equal(Proc, double.class)
        Utils.assert_equal(Proc, triple.class)
        Utils.assert_equal(false, double.lambda?) # a plain proc, not a lambda
        puts "double = #{double.class}, lambda? #{double.lambda?}"

        Utils.header("Four ways to call a proc")

        # `call` is the explicit form; `.()` and `[]` are shorthands for it, and
        # `===` (used by `case/when`) calls it too.
        Utils.assert_equal(10, double.call(5))
        Utils.assert_equal(10, double.(5))
        Utils.assert_equal(10, double[5])
        Utils.assert_equal(true, proc(&:even?) === 4)
        puts "double.call(5) = double.(5) = double[5] = #{double[5]}"

        # A proc used as a `when` condition: `===` calls it with the value.
        size = case 42
               when proc { |n| n > 100 } then :big
               when proc { |n| n > 10 } then :medium
               else :small
               end
        Utils.assert_equal(:medium, size)

        Utils.header("&block: from block to Proc and back")

        # A trailing `&name` parameter captures the block as a Proc. Now the
        # method owns an object it can store, return or pass along.
        saved = capture { |name| "hello #{name}" }
        Utils.assert_equal(Proc, saved.class)
        Utils.assert_equal("hello ana", saved.call("ana"))

        # With no block, the `&block` parameter is simply nil.
        Utils.assert_equal(nil, capture)

        # In the other direction, `&proc_object` at a call site turns a Proc
        # back into a block, so any method that yields can use it.
        Utils.assert_equal([2, 4, 6], [1, 2, 3].map(&double))
        Utils.assert_equal([3, 6], apply_to_each([1, 2], &triple))

        # Inside the method, `yield` and `block.call` run the same code.
        Utils.assert_equal([:yield, 6, :call, 6], yield_and_call(2, &triple))
        puts "[1, 2, 3].map(&double) = #{[1, 2, 3].map(&double).inspect}"

        Utils.header("Arity")

        # `arity` tells how many arguments a proc declares. Optional or splat
        # parameters give a negative number: -(required + 1).
        Utils.assert_equal(1, proc { |a| a }.arity)
        Utils.assert_equal(2, proc { |a, b| [a, b] }.arity)
        Utils.assert_equal(0, proc { 42 }.arity)
        Utils.assert_equal(-1, proc { |*all| all }.arity)
        Utils.assert_equal(-2, proc { |a, *rest| [a, rest] }.arity)
        # Watch out: for a *proc*, optional parameters don't count as
        # "variable" (procs never check arity anyway), lambdas do.
        Utils.assert_equal(1, proc { |a, b = 1| [a, b] }.arity)
        Utils.assert_equal(-2, lambda { |a, b = 1| [a, b] }.arity)

        Utils.header("Procs are lenient with arguments")

        # A proc behaves like a block: missing arguments become nil and extra
        # arguments are silently dropped. No ArgumentError.
        pair = proc { |a, b| [a, b] }
        Utils.assert_equal([1, nil], pair.call(1))
        Utils.assert_equal([1, 2], pair.call(1, 2, 3))

        # And a single array argument is splatted over the parameters.
        Utils.assert_equal([1, 2], pair.call([1, 2]))
        puts "pair.call(1) = #{pair.call(1).inspect}, pair.call([1, 2]) = #{pair.call([1, 2]).inspect}"

        # A lambda (next lesson) is the strict kind of Proc: same class,
        # different argument rules.
        strict = lambda { |a, b| [a, b] }
        Utils.assert_equal(Proc, strict.class)
        Utils.assert(strict.lambda?)
        # strict.call(1) # ArgumentError: wrong number of arguments (given 1, expected 2)
        Utils.assert_raises(ArgumentError) { strict.call(1) }

        # A proc built from `&` keeps the flavor of what was passed in.
        Utils.assert_equal(false, capture { 1 }.lambda?)
        Utils.assert_equal(true, capture(&strict).lambda?)
      end

      # Captures the block (if any) as a Proc and returns it.
      def self.capture(&block)
        block
      end

      def self.apply_to_each(items, &block)
        items.map(&block) # forwards the block to map
      end

      def self.yield_and_call(value, &block)
        [:yield, yield(value), :call, block.call(value)]
      end
    end
  end
end
