# frozen_string_literal: true

module Classes
  module Metaprogramming
    # Class 30: define_method.
    #
    # `def` is a keyword with a fixed name. `define_method(name) { ... }` is a
    # plain method call that creates a method whose name is computed at
    # runtime and whose body is a block. Because blocks are closures, the new
    # method can see local variables from where it was defined. This is how
    # Ruby writes code that writes code, where Rust would reach for a macro.
    module DefineMethod
      # A class macro written by hand. `extend`-ing this module turns its
      # methods into class methods of the target, so inside a class body
      # `my_attr_accessor :name` calls it with `self` = the class.
      module MyAttr
        def my_attr_accessor(*names)
          names.each do |name|
            ivar = :"@#{name}"
            define_method(name) { instance_variable_get(ivar) }
            define_method(:"#{name}=") { |value| instance_variable_set(ivar, value) }
          end
          names
        end
      end

      class Order
        STATUSES = %i[pending paid shipped].freeze

        attr_reader :status

        def initialize(status)
          @status = status
        end

        # One loop, three methods: pending?, paid?, shipped?. Each block
        # closes over ITS OWN `status` variable (a fresh one per iteration),
        # like a Rust `move` closure capturing the loop value.
        STATUSES.each do |status|
          define_method(:"#{status}?") { @status == status }
        end

        # define_method also accepts parameters, including keywords.
        define_method(:advance) do |by: 1|
          index = STATUSES.index(@status) + by
          @status = STATUSES.fetch(index, STATUSES.last)
        end
      end

      class Product
        extend MyAttr

        my_attr_accessor :name, :price
        attr_accessor :sku # the built-in, written in C
      end

      def self.run
        Utils.header("Generated predicates")

        order = Order.new(:pending)
        Utils.assert(order.pending?)
        Utils.assert_equal(false, order.paid?)
        Utils.assert_equal(%i[advance paid? pending? shipped? status], Order.instance_methods(false).sort)
        puts "Order got: #{Order.instance_methods(false).sort.inspect}"

        # The generated methods are ordinary methods: arguments, keywords and
        # defaults work like with `def`.
        order.advance
        Utils.assert(order.paid?)
        order.advance(by: 5)
        Utils.assert(order.shipped?)
        Utils.assert_raises(ArgumentError) { order.advance(by: 1, oops: 2) }

        Utils.header("Closures over loop variables")

        # Each lambda captured a different `n` because `each` gives every
        # iteration its own block-local variable (no JS `var` loop surprise).
        multipliers = [1, 2, 3].map { |n| ->(x) { x * n } }
        Utils.assert_equal([10, 20, 30], multipliers.map { |fn| fn.call(10) })

        # A closure sees the variable, not a copy: later changes are visible.
        counter = 0
        bump = Class.new { define_method(:bump) { counter += 1 } }.new
        bump.bump
        bump.bump
        Utils.assert_equal(2, counter)
        puts "Two calls to a define_method body changed the outer counter to #{counter}"

        # `def` is a scope gate: it can NOT see outer locals.
        #   def peek = counter # NameError: undefined local variable 'counter'

        Utils.header("A hand-written attr_accessor")

        product = Product.new
        product.name = "Lamp"
        product.price = 30
        Utils.assert_equal("Lamp", product.name)
        Utils.assert_equal(30, product.price)
        Utils.assert_equal(%i[@name @price], product.instance_variables)

        # Reading before writing gives nil, exactly like attr_accessor.
        Utils.assert_equal(nil, Product.new.name)
        Utils.assert_equal(nil, Product.new.sku)

        # From the outside both look identical...
        Utils.assert(Product.method_defined?(:price=))
        Utils.assert(Product.method_defined?(:sku=))
        # ...but `parameters` reveals our block's argument name, while the C
        # writer has an anonymous one. define_method bodies are also strict
        # like lambdas (wrong arity raises). The C version is faster: use
        # attr_accessor in real code. The point is that it is no magic, just
        # a class method that defines methods.
        Utils.assert_equal([[:req, :value]], Product.instance_method(:price=).parameters)
        Utils.assert_equal([[:req]], Product.instance_method(:sku=).parameters)
        Utils.assert_raises(ArgumentError) { product.send(:price=, 1, 2) }
        Utils.assert_equal(Product, Product.instance_method(:price=).owner)
        # `my_attr_accessor` is a class method of Product, not of every class.
        Utils.assert(Product.singleton_class.include?(MyAttr))
        Utils.assert_equal(false, Order.respond_to?(:my_attr_accessor))
        puts "product.name = #{product.name.inspect}, price = #{product.price}"

        Utils.header("define_singleton_method")

        # Adds a method to ONE object only (its singleton class, class 33).
        lamp = Product.new
        lamp.define_singleton_method(:discount) { |percent| price * (100 - percent) / 100 }
        lamp.price = 50
        Utils.assert_equal(40, lamp.discount(20))
        Utils.assert_equal(false, product.respond_to?(:discount))
        Utils.assert_equal([:discount], lamp.singleton_methods)

        # On a class object it creates a class method.
        klass = Class.new
        klass.define_singleton_method(:build) { new }
        Utils.assert_equal(klass, klass.build.class)
        puts "lamp.discount(20) => #{lamp.discount(20)}"
      end
    end
  end
end
