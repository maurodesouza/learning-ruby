# frozen_string_literal: true

# `require_relative` loads a file relative to THIS file, once. It's the
# closest thing to Rust's `mod fruit;`, but it only runs code: the namespace
# comes from the `module` keyword inside the file (see src/modules/).
require_relative "../../modules/fruit"
require_relative "../../modules/path/to/deep"

module Classes
  module Basic
    # Class 16: modules as namespaces.
    #
    # A module is a container for methods and constants that can't be
    # instantiated. This class uses them like Rust's `mod`: to group code and
    # avoid name clashes. (Using modules as mixins, and `module_function`,
    # come in class 24.)
    module Modules
      SCOPE = "lesson"

      module Outer
        SCOPE = "outer"

        # Written *inside* `module Outer`: Outer is part of the lexical scope.
        module Inner
          def self.scope = SCOPE
          def self.nesting = Module.nesting
        end
      end

      # Compact style: only Outer::Compact is opened, Outer is NOT part of
      # the lexical scope. SCOPE is looked up in Outer::Compact, then in the
      # enclosing `module Modules` (the lesson), so it finds "lesson"!
      module Outer::Compact
        def self.scope = SCOPE
        def self.nesting = Module.nesting
      end

      # A module can define a constant that shadows a top-level one.
      module Shadow
        String = "not the String class"

        def self.local = String
        def self.top_level = ::String # a leading :: means "start at the top"
      end

      def self.run
        Utils.header("Calling into other files")

        # Every call mirrors learning-rust's class 15.
        Utils.assert_equal("Fruits module!!", Fruit.fruit_module)
        Utils.assert_equal("Apple!!", Fruit::Apple.apple)
        Utils.assert_equal("Orange!!", Fruit::Orange.orange)
        Utils.assert_equal("Module path!!", Path.module_path)
        Utils.assert_equal("Path to!!", Path::To.path_to)
        Utils.assert_equal("Path to module!! (Path to!!)", Path::To::Deep.call)
        puts "#{Fruit::Apple.apple} #{Fruit::Orange.orange} #{Path::To::Deep.call}"

        # Rust's `use x as y` is just assigning the module to a variable or
        # a constant: modules are ordinary objects.
        deep = Path::To::Deep
        Utils.assert_equal(Path::To::Deep.call, deep.call)
        Utils.assert_equal(Module, deep.class)
        Utils.assert_equal("Path::To::Deep", deep.name)

        # require_relative remembers what it loaded: a second call is a no-op
        # that returns false (it returned true the first time).
        Utils.assert_equal(false, require_relative("../../modules/fruit"))

        Utils.header("Constants and ::")

        # `::` reaches into a namespace for constants (and classes, which are
        # constants too).
        Utils.assert_equal("all year", Fruit::SEASON)
        Utils.assert_equal("red", Fruit::Apple::COLOR)
        Utils.assert_equal([Fruit::Apple, Fruit::Orange], Fruit.all)
        Utils.assert_equal(%i[Apple Orange SEASON], Fruit.constants.sort)

        # Nested style vs compact style inside the fruit files: both find the
        # season, but Orange had to write Fruit::SEASON explicitly.
        Utils.assert_equal("all year", Fruit::Apple.season)
        Utils.assert_equal("all year", Fruit::Orange.season)

        Utils.header("private_constant")

        # Usable inside Fruit, invisible from outside.
        Utils.assert_equal("fruit salad", Fruit.recipe)
        # Fruit::RECIPE # NameError: private constant Fruit::RECIPE referenced
        Utils.assert_raises(NameError) { Fruit::RECIPE }
        # It still exists, it's just hidden from `Fruit.constants`.
        Utils.assert(Fruit.const_defined?(:RECIPE))
        Utils.assert_equal(false, Fruit.constants.include?(:RECIPE))
        puts "Fruit.recipe = #{Fruit.recipe.inspect}, but Fruit::RECIPE raises NameError"

        Utils.header("Lexical scope: nested vs compact")

        # A bare constant is looked up first in the *lexical* scope (the
        # `module` keywords surrounding the code, listed by Module.nesting),
        # then in the ancestors of the innermost one, then at the top level.
        Utils.assert_equal("outer", Outer::Inner.scope)
        Utils.assert_equal("lesson", Outer::Compact.scope)
        Utils.assert_equal([Outer::Inner, Outer, Modules, Basic], Outer::Inner.nesting.first(4))
        Utils.assert_equal([Outer::Compact, Modules, Basic], Outer::Compact.nesting.first(3))
        puts "Inner sees SCOPE = #{Outer::Inner.scope.inspect}, Compact sees #{Outer::Compact.scope.inspect}"
        # That surprise is why the nested style is the safer default.

        Utils.header("Top-level constants with ::String")

        Utils.assert_equal("not the String class", Shadow.local)
        Utils.assert_equal(String, Shadow.top_level)
        Utils.assert_equal(Class, Shadow.top_level.class)

        # Modules can't be instantiated: that's what classes are for.
        Utils.assert_raises(NoMethodError) { Fruit.new }
      end
    end
  end
end
