# frozen_string_literal: true

module Classes
  module Basic
    # Class 2: scopes.
    #
    # Ruby has four kinds of variables and the first character of the name
    # tells you which one it is: `local`, `@instance`, `@@class` and `$global`.
    # There is no shadowing with `let` like in Rust: `def`, `class` and
    # `module` open a brand new, empty local scope ("scope gates"), while
    # blocks share the scope around them (they are closures, like JS arrows).
    module Scopes
      # A class variable (`@@`) is shared by the class, all its instances AND
      # all its subclasses. That last part is usually a surprise.
      class Animal
        @@created = 0

        def self.created = @@created

        def initialize
          @@created += 1
        end
      end

      # The subclass does not get its own `@@created`: it writes the parent's.
      class Dog < Animal; end

      # A class-level instance variable (`@` written in the class body or in a
      # `self.` method) belongs only to that class object. Subclasses do NOT
      # inherit it: in Drone it starts as nil until Drone sets its own. That
      # isolation is why it is the preferred tool.
      class Robot
        @built = 0

        class << self
          attr_reader :built

          def build!
            @built += 1
          end

          def reset! = @built = 0
        end

        def initialize(name)
          @name = name # an instance variable: one per object
        end

        def name = @name
      end

      class Drone < Robot
        @built = 0 # its own counter, unrelated to Robot's
      end

      def self.run
        Utils.header("Local variables")

        # A local lives from its first assignment to the end of its scope.
        greeting = "hi"
        Utils.assert_equal("local-variable", defined?(greeting))
        puts "greeting = #{greeting.inspect}"

        Utils.header("def is a scope gate")

        # Unlike a JS function or a Rust closure, a `def` does NOT see the
        # locals around it. Inside `read_outer`, `greeting` is just an unknown
        # name, so Ruby tries to call a method with that name and fails.
        error = Utils.assert_raises(NameError) { read_outer }
        puts "A def can't see outer locals: #{error.class}"

        # If you need state across methods, use an instance variable, a
        # constant or pass it as an argument.
        Utils.assert_equal("hi!", shout(greeting))

        Utils.header("Blocks see and modify the outer scope")

        # Blocks are closures: they read AND reassign locals of the enclosing
        # scope. No `mut`, no `move`, no borrow checker.
        total = 0
        [1, 2, 3].each { |n| total += n }
        Utils.assert_equal(6, total)
        puts "The block updated total to #{total}"

        # A variable created *inside* a block dies with the block.
        [1].each { |n| created_inside = n * 10; Utils.assert_equal(10, created_inside) }
        Utils.assert_equal(nil, defined?(created_inside))

        # Block parameters shadow outer names, and block-local variables
        # (after `;`) are guaranteed fresh even if the name exists outside.
        x = "outer x"
        y = "outer y"
        [1].each do |x; y|
          y = x * 100
          Utils.assert_equal(100, y)
        end
        Utils.assert_equal("outer x", x)
        Utils.assert_equal("outer y", y)

        # A closure can even keep a local alive after its scope ended.
        counter = make_counter
        counter.call
        Utils.assert_equal(2, counter.call)

        Utils.header("Instance variables (@)")

        # `@name` belongs to `self`, the current object. Every Robot has its own.
        a = Robot.new("R2")
        b = Robot.new("C3")
        Utils.assert_equal(%w[R2 C3], [a.name, b.name])
        Utils.assert_equal([:@name], a.instance_variables)

        Utils.header("Class variables (@@) vs class-level instance variables")

        # Creating a Dog bumps the counter that Animal sees too: @@ is shared
        # through the whole hierarchy.
        before = Animal.created
        Dog.new # only a Dog is created...
        Utils.assert_equal(before + 1, Animal.created) # ...and Animal sees it
        # Dog has no @@created of its own: the only one lives in Animal.
        Utils.assert_equal([:@@created], Animal.class_variables(false))
        Utils.assert_equal([], Dog.class_variables(false))

        # The class-level instance variables are independent per class.
        Robot.reset!
        Drone.reset!
        Robot.build!
        Robot.build!
        Drone.build!
        Utils.assert_equal([2, 1], [Robot.built, Drone.built])
        puts "Robot built #{Robot.built}, Drone built #{Drone.built}"

        # Without its own `@built = 0`, a subclass would just read nil.
        Utils.assert_equal(nil, Class.new(Robot).built)

        Utils.header("Global variables ($)")

        # Globals are visible everywhere, even inside a `def`. That's exactly
        # why you should almost never create one. Ruby ships many built-in
        # ones, like `$stdout` (where `puts` writes) and `$PROGRAM_NAME`.
        Utils.assert_equal("global-variable", defined?($stdout))
        Utils.assert($stdout.respond_to?(:puts))

        # Demo only: a uniquely named global (it lives until the process ends,
        # so we reset it here to keep the lesson repeatable).
        $learning_ruby_counter = 0
        bump_global
        bump_global
        Utils.assert_equal(2, $learning_ruby_counter)

        Utils.header("defined?")

        # `defined?` is a keyword that never raises: it answers with a string
        # describing the expression, or nil.
        Utils.assert_equal("local-variable", defined?(total))
        Utils.assert_equal("method", defined?(puts))
        Utils.assert_equal("method", defined?(1 + 1)) # `+` is a method call
        Utils.assert_equal("constant", defined?(String))
        Utils.assert_equal("global-variable", defined?($learning_ruby_counter))
        Utils.assert_equal(nil, defined?(@nothing_here))
        Utils.assert_equal(nil, defined?(no_such_thing))
      end

      def self.read_outer
        greeting # NameError: the outer local is not visible here
      end

      def self.shout(text) = "#{text}!"

      def self.bump_global
        $learning_ruby_counter += 1
      end

      # Returns a lambda that remembers `count` after this method returned.
      def self.make_counter
        count = 0
        -> { count += 1 }
      end
    end
  end
end
