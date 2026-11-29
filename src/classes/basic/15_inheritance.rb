# frozen_string_literal: true

module Classes
  module Basic
    # Class 15: inheritance.
    #
    # Rust has no inheritance (it uses traits); Ruby has classic single
    # inheritance like JS classes: `class Dog < Animal` gets every method of
    # Animal and may override any of them. A class has exactly ONE parent;
    # sharing behaviour across unrelated classes is done with mixins
    # (modules, class 24).
    module Inheritance
      class Animal
        attr_reader :name

        def initialize(name)
          @name = name
        end

        def speak = "..."

        def describe = "#{name} says #{speak}" # calls the *overridden* speak

        # Ruby has no `abstract` keyword. The convention is to raise
        # NotImplementedError in methods subclasses must provide.
        def legs = raise(NotImplementedError, "#{self.class} must implement legs")

        private

        def secret = "private but inherited"
      end

      class Dog < Animal
        attr_reader :breed

        # `super(name)` calls Animal#initialize with exactly these arguments.
        def initialize(name, breed)
          super(name)
          @breed = breed
        end

        def speak = "Woof"

        def legs = 4

        # Private methods are inherited and callable without a receiver.
        def reveal = secret
      end

      class Puppy < Dog
        # Overriding and extending: `super` (no parentheses!) forwards the
        # SAME arguments this method received, then we add to the result.
        def speak = "#{super}!"
      end

      # Three flavours of super, side by side.
      class Base
        def greet(name = "nobody", punctuation = ".") = "Hello #{name}#{punctuation}"
      end

      class ImplicitSuper < Base
        def greet(name, punctuation) = super # forwards (name, punctuation)
      end

      class EmptySuper < Base
        def greet(_name, _punctuation) = super() # forwards nothing
      end

      class ExplicitSuper < Base
        def greet(name, _punctuation) = super(name.upcase) # forwards what you pass
      end

      def self.run
        Utils.header("Subclasses and overriding")

        rex = Dog.new("Rex", "lab")
        Utils.assert_equal("Rex", rex.name) # inherited attr_reader
        Utils.assert_equal("lab", rex.breed)
        Utils.assert_equal("Rex says Woof", rex.describe)
        Utils.assert_equal("Tom says ...", Animal.new("Tom").describe)
        puts rex.describe

        # Puppy inherits initialize from Dog and extends speak.
        bit = Puppy.new("Bit", "pug")
        Utils.assert_equal("Bit says Woof!", bit.describe)
        puts bit.describe

        Utils.header("super, super() and super(x)")

        # Bare `super` passes along this method's arguments implicitly.
        Utils.assert_equal("Hello Ana!", ImplicitSuper.new.greet("Ana", "!"))
        # `super()` passes none, so the parent's defaults kick in.
        Utils.assert_equal("Hello nobody.", EmptySuper.new.greet("Ana", "!"))
        # `super(x)` passes exactly x.
        Utils.assert_equal("Hello ANA.", ExplicitSuper.new.greet("Ana", "!"))

        Utils.header("Abstract-like methods")

        Utils.assert_equal(4, rex.legs)
        error = Utils.assert_raises(NotImplementedError) { Animal.new("Blob").legs }
        puts "Animal#legs raises #{error.class}"
        # Careful: NotImplementedError is a ScriptError, not a StandardError,
        # so a bare `rescue` does NOT catch it.
        Utils.assert_equal(false, NotImplementedError.ancestors.include?(StandardError))

        Utils.header("Visibility is inherited")

        Utils.assert_equal("private but inherited", rex.reveal)
        Utils.assert_raises(NoMethodError) { rex.secret }

        Utils.header("Method lookup: superclass and ancestors")

        # Each class has one superclass; the chain ends at BasicObject.
        Utils.assert_equal(Dog, Puppy.superclass)
        Utils.assert_equal(Animal, Dog.superclass)
        Utils.assert_equal(Object, Animal.superclass)
        Utils.assert_equal(BasicObject, Object.superclass)
        Utils.assert_equal(nil, BasicObject.superclass)

        # `ancestors` is the full lookup order, and it also includes mixed-in
        # modules like Kernel (where puts, raise and friends live). Ruby
        # walks this list until it finds the method.
        # (Libraries can mix extra modules into Object, so we only check the
        # parts we control plus the fixed ends.)
        chain = Puppy.ancestors
        Utils.assert_equal([Puppy, Dog, Animal, Object], chain.first(4))
        Utils.assert_equal([Kernel, BasicObject], chain.last(2))
        puts "Puppy.ancestors = #{chain.map { |c| c.name.split("::").last }.inspect}"

        # Where a method is defined, as found by that lookup.
        Utils.assert_equal(Puppy, bit.method(:speak).owner)
        Utils.assert_equal(Dog, bit.method(:legs).owner)
        Utils.assert_equal(Animal, bit.method(:describe).owner)

        Utils.header("is_a?, kind_of? and instance_of?")

        # is_a? (alias kind_of?) follows the chain; instance_of? is exact.
        Utils.assert(bit.is_a?(Animal))
        Utils.assert(bit.kind_of?(Dog))
        Utils.assert(bit.instance_of?(Puppy))
        Utils.assert_equal(false, bit.instance_of?(Dog))
        # Class comparison operators read like "is a subclass of".
        Utils.assert(Puppy < Animal)
        Utils.assert_equal(nil, Dog < String) # unrelated classes

        # Only one parent: `class Cat < Animal, Other` is a SyntaxError.
      end
    end
  end
end
