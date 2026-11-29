# frozen_string_literal: true

module Classes
  module Blocks
    # Class 22: method objects.
    #
    # In JS, `obj.fn` gives you the function; in Ruby, `obj.fn` *calls* it
    # (parentheses are optional). To get a method as a value you ask for it
    # with `method(:name)`, which returns a Method object you can call, pass
    # as a block or compose with other callables.
    module MethodObjects
      # A small class to grab methods from.
      class Temperature
        def initialize(celsius)
          @celsius = celsius
        end

        def to_fahrenheit
          (@celsius * 9 / 5) + 32
        end

        def add(delta, scale: :celsius)
          "#{@celsius + delta} #{scale}"
        end
      end

      def self.run
        Utils.header("method(:name) returns a Method object")

        # The Method is bound to its receiver: calling it later still uses
        # that same object (and its state).
        boiling = Temperature.new(100)
        to_f = boiling.method(:to_fahrenheit)
        Utils.assert_equal(Method, to_f.class)
        Utils.assert_equal(212, to_f.call)
        Utils.assert_equal(212, to_f.()) # same shorthands as procs
        Utils.assert_equal(boiling, to_f.receiver)
        puts "boiling.method(:to_fahrenheit).call = #{to_f.call}"

        # It knows its name, where it was defined and its arity
        # (-2: one required positional plus optional keywords).
        add = boiling.method(:add)
        Utils.assert_equal(:add, add.name)
        Utils.assert_equal(Temperature, add.owner)
        Utils.assert_equal(-2, add.arity)
        Utils.assert_equal(0, to_f.arity)
        Utils.assert_equal("105 kelvin", add.call(5, scale: :kelvin))

        # Methods from modules report the module as owner: `puts` lives in
        # Kernel, `upcase` in String.
        Utils.assert_equal(Kernel, method(:puts).owner)
        Utils.assert_equal(String, "a".method(:upcase).owner)

        # Methods are strict like lambdas, and to_proc gives you a lambda.
        Utils.assert_raises(ArgumentError) { add.call }
        Utils.assert(add.to_proc.lambda?)

        Utils.header("Passing a method as a block: &method(:name)")

        # `&` calls `to_proc` on the object and passes the result as the block,
        # so a Method can stand in wherever a block is expected.
        Utils.assert_equal([2, 3, 4], [1, 2, 3].map(&method(:increment)))
        temps = [0, 100].map { |c| Temperature.new(c) }.map(&:to_fahrenheit)
        Utils.assert_equal([32, 212], temps)
        puts "[1, 2, 3].map(&method(:increment)) = #{[1, 2, 3].map(&method(:increment)).inspect}"

        Utils.header("&:symbol and Symbol#to_proc")

        # `&:upcase` works the same way: Symbol#to_proc returns a proc that
        # calls the method named by the symbol on its first argument.
        Utils.assert_equal(%w[A B], %w[a b].map(&:upcase))
        upcase = :upcase.to_proc
        Utils.assert_equal("HI", upcase.call("hi"))
        Utils.assert(upcase.lambda?)
        # Extra arguments are forwarded to the method: :+.to_proc.(1, 2) is 1 + 2.
        Utils.assert_equal(3, :+.to_proc.call(1, 2))
        Utils.assert_equal(10, [1, 2, 3, 4].reduce(&:+))
        puts "%w[a b].map(&:upcase) = #{%w[a b].map(&:upcase).inspect}"

        Utils.header("Composition with >> and <<")

        # `f >> g` builds "first f, then g" (a pipeline, like `x |> f |> g`);
        # `f << g` builds "first g, then f" (math-style f(g(x))). Procs,
        # lambdas and Methods all compose, and the result is a new callable.
        double = ->(n) { n * 2 }
        inc = method(:increment)
        double_then_inc = double >> inc
        inc_then_double = double << inc
        Utils.assert_equal(11, double_then_inc.call(5)) # (5 * 2) + 1
        Utils.assert_equal(12, inc_then_double.call(5)) # (5 + 1) * 2
        puts "(double >> inc).(5) = #{double_then_inc.(5)}, (double << inc).(5) = #{inc_then_double.(5)}"

        # Composing a Method returns a lambda, and since the pieces are just
        # callables, the composed result can itself be passed with `&`.
        Utils.assert((inc >> double).lambda?)
        shout = :upcase.to_proc >> ->(s) { "#{s}!" }
        Utils.assert_equal(%w[HEY! YO!], %w[hey yo].map(&shout))

        Utils.header("Unbound methods")

        # `Class#instance_method` gets a method *without* a receiver: an
        # UnboundMethod. You can't call it until you bind it to an instance
        # of the right class.
        unbound = Temperature.instance_method(:to_fahrenheit)
        Utils.assert_equal(UnboundMethod, unbound.class)
        # unbound.call # NoMethodError: undefined method 'call' for an instance of UnboundMethod
        Utils.assert_equal(false, unbound.respond_to?(:call))

        # `bind(obj)` returns a Method; `bind_call(obj, *args)` binds and calls
        # in one step (and is faster, as it skips the intermediate object).
        freezing = Temperature.new(0)
        Utils.assert_equal(32, unbound.bind(freezing).call)
        Utils.assert_equal(32, unbound.bind_call(freezing))
        puts "Temperature#to_fahrenheit bound to 0C = #{unbound.bind_call(freezing)}"

        # Binding to an object of an unrelated class is a TypeError.
        Utils.assert_raises(TypeError) { unbound.bind("not a temperature") }

        # A classic use: call the original implementation even if an object
        # overrides it (here, Object#class works on anything). And unbinding a
        # Method gives back the same UnboundMethod.
        Utils.assert_equal(Integer, Object.instance_method(:class).bind_call(42))
        Utils.assert_equal(boiling.method(:add).unbind, Temperature.instance_method(:add))
      end

      def self.increment(n)
        n + 1
      end
    end
  end
end
