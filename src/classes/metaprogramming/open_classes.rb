# frozen_string_literal: true

require "stringio"

module Classes
  module Metaprogramming
    # Class 28: open classes and monkey patching.
    #
    # In Rust an `impl` block can only add inherent methods to a type of your
    # own crate. In Ruby a class body is just code that runs: `class Foo` opens
    # the class if it already exists, so anyone can add or replace methods at
    # any time, even on String or Integer. That power has a name when it is
    # used on someone else's class: monkey patching.
    module OpenClasses
      class Point
        attr_reader :x, :y

        def initialize(x, y)
          @x = x
          @y = y
        end
      end

      # Same name again: this does NOT create a new class, it reopens the one
      # above and keeps adding to it (think of it as a second `impl Point`).
      class Point
        def to_s
          "(#{x}, #{y})"
        end
      end

      def self.run
        Utils.header("Classes are never closed")

        # Both `class Point` blocks wrote into the very same class object.
        point = Point.new(1, 2)
        Utils.assert_equal("(1, 2)", point.to_s)
        Utils.assert(Point.instance_methods(false).include?(:x))
        Utils.assert(Point.instance_methods(false).include?(:to_s))
        puts "Point#to_s from the reopened class: #{point}"

        # Reopening must agree with the original superclass:
        #   class Point < Array; end # TypeError: superclass mismatch for class Point
        Utils.assert_equal(Object, Point.superclass)

        patch_string
        undo_check
      end

      # Every patch on String lives in this method, so its `ensure` can undo
      # them all, even if an assertion fails halfway.
      def self.patch_string
        Utils.header("Monkey patching a core class")

        # At the top of a file you would write:
        #   class String
        #     def yell = "#{upcase}!"
        #   end
        # The `class` keyword is not allowed inside a method, so here we use
        # `define_method` (class 30), which does exactly the same at runtime.
        Utils.assert_equal(false, "".respond_to?(:yell))
        String.define_method(:yell) { "#{upcase}!" }

        # It works on EVERY string in the process, including literals created
        # by code that never heard of our patch. That is the whole problem.
        Utils.assert_equal("HELLO!", "hello".yell)
        Utils.assert("".respond_to?(:yell))
        puts "\"hello\".yell => #{'hello'.yell.inspect}"

        Utils.header("Risk: two patches with the same name")

        # Imagine two gems that both add String#yell. The last one loaded
        # silently wins; Ruby only warns about it when warnings are on (-w).
        _, warning = capture_warnings { String.define_method(:yell) { "#{upcase}!!!" } }
        Utils.assert(warning.include?("method redefined"))
        Utils.assert_equal("HELLO!!!", "hello".yell)
        puts "The second gem won: #{'hello'.yell.inspect} (warning: #{warning[/method redefined[^\n]*/]})"

        Utils.header("Risk: changing existing behavior")

        # Worse: a patch can replace a method that already exists. Every
        # caller of String#squeeze in the whole program now gets the new
        # behavior, with no error at all. We keep the original UnboundMethod
        # so we can put it back.
        original_squeeze = String.instance_method(:squeeze)
        Utils.assert_equal("abc", "aabbcc".squeeze)
        capture_warnings { String.define_method(:squeeze) { |*| "squeezed?" } }
        Utils.assert_equal("squeezed?", "aabbcc".squeeze)
        puts "After the patch, \"aabbcc\".squeeze => #{'aabbcc'.squeeze.inspect}"
      ensure
        # Lessons share one process, so we MUST undo every patch on a core
        # class. remove_method deletes the definition from String itself.
        String.send(:remove_method, :yell) if String.method_defined?(:yell, false)
        if original_squeeze
          String.send(:remove_method, :squeeze)
          String.define_method(:squeeze, original_squeeze)
        end
      end

      # By now patch_string's ensure has run: prove String is back to normal.
      def self.undo_check
        Utils.header("Undoing the patches")

        Utils.assert_equal(false, "".respond_to?(:yell))
        Utils.assert_raises(NoMethodError) { "hello".yell }
        Utils.assert_equal("abc", "aabbcc".squeeze)
        puts "String#yell removed, String#squeeze restored: #{'aabbcc'.squeeze.inspect}"

        # The scoped alternative is a refinement (class 27): `refine String`
        # inside a module, then `using` it. The patch is visible only in the
        # files that opt in, so it can't leak into other code like this did.
        Utils.assert_equal(Module, Module.instance_method(:refine).owner)
      end

      # Turns warnings on and swaps $stderr for a StringIO while the block
      # runs, returning [block result, everything written to stderr].
      def self.capture_warnings
        original_stderr = $stderr
        original_verbose = $VERBOSE
        $stderr = StringIO.new
        $VERBOSE = true
        result = yield
        [result, $stderr.string]
      ensure
        $stderr = original_stderr
        $VERBOSE = original_verbose
      end
    end
  end
end
