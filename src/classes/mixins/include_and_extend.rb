# frozen_string_literal: true

module Classes
  module Mixins
    # Class 24: include and extend.
    #
    # Ruby has single inheritance, but a module can be "mixed in" to any
    # number of classes to share behavior. It is close to a Rust trait with
    # default methods (or a JS mixin), except the methods are copied into the
    # lookup chain at runtime instead of being checked at compile time.
    module IncludeAndExtend
      # Mixin: needs the including class to provide `name`.
      module Greetable
        def greet
          "Hi, I'm #{name}"
        end
      end

      # Mixin meant to be used with `extend`: its methods become class methods.
      module Countable
        def instances_label
          "#{name.split('::').last} objects"
        end
      end

      class Person
        include Greetable # instance methods for every Person
        extend Countable  # singleton (class-level) methods for Person itself

        attr_reader :name

        def initialize(name)
          @name = name
        end
      end

      # `module_function` makes each method both a private instance method
      # (for includers) and a public module-level function (like Math.sqrt).
      module Geometry
        module_function

        def square(n)
          n * n
        end
      end

      # The `included` hook idiom: one `include` adds instance AND class
      # methods. Ruby calls `self.included(base)` with the including class.
      module Validatable
        def self.included(base)
          base.extend(ClassMethods)
        end

        module ClassMethods
          def validations
            @validations ||= []
          end

          def validates(field)
            validations << field
          end
        end

        def valid?
          self.class.validations.all? { |field| !public_send(field).to_s.empty? }
        end
      end

      class Signup
        include Validatable
        validates :email # a class method, available thanks to the hook

        attr_reader :email

        def initialize(email)
          @email = email
        end
      end

      def self.run
        Utils.header("include: module methods become instance methods")

        ana = Person.new("Ana")
        Utils.assert_equal("Hi, I'm Ana", ana.greet)
        Utils.assert(Person.include?(Greetable))
        # Person.greet # NoMethodError: include does not add class methods
        Utils.assert_equal(false, Person.respond_to?(:greet))
        puts "ana.greet => #{ana.greet}"

        Utils.header("extend: module methods become singleton methods")

        # `extend` adds the module's methods to *one object*. On a class, that
        # object is the class itself, so they become class methods.
        Utils.assert_equal("Person objects", Person.instances_label)
        Utils.assert_equal(false, ana.respond_to?(:instances_label))

        # You can also extend a single instance: only that object changes.
        bob = Person.new("Bob")
        robot = Module.new { def beep = "#{name} says beep" }
        bob.extend(robot)
        Utils.assert_equal("Bob says beep", bob.beep)
        Utils.assert_equal(false, ana.respond_to?(:beep))
        Utils.assert(bob.singleton_class.include?(robot))
        puts "bob.beep => #{bob.beep} (ana can't beep)"

        Utils.header("module_function")

        # Called on the module like a namespaced function...
        Utils.assert_equal(9, Geometry.square(3))
        # ...and also available, privately, to classes that include it.
        calculator = Class.new { include Geometry; def area(side) = square(side) }.new
        Utils.assert_equal(16, calculator.area(4))
        # calculator.square(4) # NoMethodError: private method 'square' called
        Utils.assert_raises(NoMethodError) { calculator.square(4) }
        puts "Geometry.square(3) = #{Geometry.square(3)}"

        Utils.header("ancestors: where included modules live")

        # `include` inserts the module right *after* the class in the method
        # lookup chain: Person's own methods win, then Greetable, then Object.
        ancestors = Person.ancestors
        Utils.assert_equal([Person, Greetable, Object], ancestors.first(3))
        Utils.assert(ancestors.include?(Kernel)) # Object itself includes Kernel
        puts "Person.ancestors.first(4) = #{ancestors.first(4).map { |m| m.name.split('::').last }.inspect}"

        # `extend` modules don't show up there; they live in the ancestors of
        # the *singleton class*.
        Utils.assert_equal(false, ancestors.include?(Countable))
        Utils.assert(Person.singleton_class.ancestors.include?(Countable))

        Utils.header("is_a? works with modules")

        # A module behaves like an interface for type checks: an object
        # "is a" module it includes, and `===` makes `case` work with it.
        Utils.assert(ana.is_a?(Greetable))
        Utils.assert(Greetable === ana)
        Utils.assert_equal(false, ana.is_a?(Countable))
        Utils.assert(bob.is_a?(robot)) # extended objects count too
        Utils.assert(3.is_a?(Comparable)) # Integer includes Comparable

        Utils.header("self.included + ClassMethods")

        # Including Validatable gave Signup both `valid?` and `validates`.
        Utils.assert_equal([:email], Signup.validations)
        Utils.assert(Signup.new("a@b.c").valid?)
        Utils.assert_equal(false, Signup.new("").valid?)
        Utils.assert(Signup.singleton_class.include?(Validatable::ClassMethods))
        puts "Signup.validations = #{Signup.validations.inspect}, valid? with '' = #{Signup.new('').valid?}"
      end
    end
  end
end
