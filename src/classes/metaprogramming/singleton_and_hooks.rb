# frozen_string_literal: true

module Classes
  module Metaprogramming
    # Class 33: singleton classes and hooks.
    #
    # Every object has a hidden, private class of its own, the singleton
    # class (also called eigenclass). Methods defined on "just this object"
    # live there, and class methods are simply singleton methods of a class
    # object. Ruby also calls hook methods when things happen to classes and
    # modules (subclassed, included, a method added...), which is how
    # libraries register plugins without any config file.
    module SingletonAndHooks
      class Robot
        # `class << self` opens the singleton class of Robot: everything in
        # here becomes a class method, same as writing `def self.build`.
        class << self
          def build = new

          def models = %w[r2 c3]
        end
      end

      # inherited(subclass) runs every time someone writes `class X < Plugin`.
      class Plugin
        @registry = []

        class << self
          attr_reader :registry

          def inherited(subclass)
            super
            Plugin.registry << subclass
          end
        end
      end

      class CsvExport < Plugin; end
      class PdfExport < Plugin; end

      # included / extended / prepended receive the target module or class.
      module Tracked
        EVENTS = []

        def self.included(base) = EVENTS << [:included, base]
        def self.extended(base) = EVENTS << [:extended, base]
        def self.prepended(base) = EVENTS << [:prepended, base]
      end

      class Invoice
        include Tracked
      end

      class Receipt
        prepend Tracked
      end

      # method_added(name) runs after each `def` in the class body.
      class Recipe
        @added = []

        def self.method_added(name)
          super
          @added << name
        end

        def self.added = @added

        def mix; end

        def bake; end
      end

      def self.run
        Utils.header("The singleton class of an object")

        # `def obj.name` adds a method to one object only. Other instances of
        # the same class don't get it.
        robot = Robot.new
        other = Robot.new
        def robot.greet = "beep"
        Utils.assert_equal("beep", robot.greet)
        Utils.assert_equal(false, other.respond_to?(:greet))
        Utils.assert_equal([:greet], robot.singleton_methods)
        puts "robot.greet => #{robot.greet.inspect}, other robot can't greet"

        # The method lives in the object's singleton class, which sits between
        # the object and its real class during method lookup.
        Utils.assert(robot.singleton_class.instance_methods(false).include?(:greet))
        Utils.assert_equal(Robot, robot.singleton_class.superclass)
        Utils.assert_equal(Robot, robot.class) # `class` skips the singleton class

        # Some objects can't have one: Integers and Symbols are immediates.
        # def 5.greet = "hi" # SyntaxError
        Utils.assert_raises(TypeError) { 5.singleton_class }

        Utils.header("Class methods live in the singleton class")

        Utils.assert_equal(Robot, Robot.build.class)
        Utils.assert_equal(%i[build models], Robot.singleton_methods.sort)
        Utils.assert(Robot.singleton_class.method_defined?(:build))
        Utils.assert_equal(false, Robot.method_defined?(:build)) # not an instance method
        puts "Robot.singleton_methods => #{Robot.singleton_methods.sort.inspect}"

        # Subclasses inherit class methods because the singleton class of a
        # subclass inherits from the singleton class of its parent.
        droid = Class.new(Robot)
        Utils.assert_equal(%w[r2 c3], droid.models)
        Utils.assert_equal(Robot.singleton_class, droid.singleton_class.superclass)

        Utils.header("inherited: a plugin registry")

        # The registry filled itself while the file was loading.
        Utils.assert_equal([CsvExport, PdfExport], Plugin.registry.first(2))
        puts "Plugins registered on load: #{Plugin.registry.first(2).map { |k| k.name.split('::').last }.inspect}"

        # The hook fires for anonymous classes too. A fresh base per run keeps
        # this demo repeatable.
        seen = []
        base = Class.new { define_singleton_method(:inherited) { |sub| seen << sub } }
        child = Class.new(base)
        grandchild = Class.new(child)
        Utils.assert_equal([child, grandchild], seen)

        Utils.header("included, extended, prepended")

        Utils.assert(Tracked::EVENTS.include?([:included, Invoice]))
        Utils.assert(Tracked::EVENTS.include?([:prepended, Receipt]))
        # `prepend` puts the module BEFORE the class in the lookup chain.
        Utils.assert_equal([Tracked, Receipt], Receipt.ancestors.first(2))
        Utils.assert_equal([Invoice, Tracked], Invoice.ancestors.first(2))

        # extended fires when a single object gets the module's methods.
        target = Object.new
        target.extend(Tracked)
        Utils.assert_equal([:extended, target], Tracked::EVENTS.last)
        Utils.assert(target.singleton_class.include?(Tracked))
        puts "Tracked saw: #{Tracked::EVENTS.map(&:first).uniq.inspect}"

        Utils.header("method_added")

        # Recipe recorded its own method names as they were defined. Rails
        # used this trick for things like "the next def is an action".
        Utils.assert_equal(%i[mix bake], Recipe.added)
        puts "Recipe.added => #{Recipe.added.inspect}"
      end
    end
  end
end
