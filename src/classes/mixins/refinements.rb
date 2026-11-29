# frozen_string_literal: true

module Classes
  module Mixins
    # Class 27: refinements.
    #
    # Ruby classes are open: anyone can add methods to String at runtime
    # ("monkey patching"). That is powerful but global, so one gem's patch can
    # break another's code. Refinements are *scoped* monkey patches: the new
    # methods exist only in code that explicitly opts in with `using`, a bit
    # like a Rust extension trait that is only usable where it is imported.
    module Refinements
      # A refinement module: `refine String` holds the patched methods.
      module StringShout
        refine String do
          def shout
            "#{upcase}!"
          end

          # Refinements can also override existing methods, still scoped.
          def length
            "refined length: #{super}"
          end
        end
      end

      # A refinement for Integer, to show several can coexist.
      module IntegerMinutes
        refine Integer do
          def minutes = self * 60
        end
      end

      # Code that opts in. `using` is not allowed inside a method body; it
      # must be at the top level of a file or directly in a class/module body.
      # From that line to the end of this module body, refinements are on.
      module Loudspeaker
        using StringShout
        using IntegerMinutes

        def self.announce(text) = text.shout
        def self.length_of(text) = text.length
        def self.seconds_in(minutes) = minutes.minutes

        # Dynamic calls written here also see the refinement: `send`,
        # `&:shout` and, on this Ruby (4.0), `respond_to?` too (older Rubies
        # ignored refinements in respond_to?, so don't rely on it if you must
        # support them).
        def self.via_send(text) = text.send(:shout)
        def self.via_symbol(texts) = texts.map(&:shout)
        def self.responds?(text) = text.respond_to?(:shout)

        # Module.used_modules lists the refinements active at this spot.
        def self.active = Module.used_modules
      end

      # Same file, but this module body never activated the refinement.
      module Bystander
        def self.announce(text) = text.shout
      end

      def self.run
        Utils.header("Without using, the method doesn't exist")

        # `run` is outside Loudspeaker's body, so String is untouched here.
        Utils.assert_equal(false, "hi".respond_to?(:shout))
        # "hi".shout # NoMethodError: undefined method 'shout' for an instance of String
        error = Utils.assert_raises(NoMethodError) { "hi".shout }
        puts "\"hi\".shout outside `using` raises #{error.class}"

        # Defining the refinement alone changes nothing, either.
        Utils.assert_equal(2, "hi".length)

        Utils.header("Inside a `using` scope, it does")

        Utils.assert_equal("HELLO!", Loudspeaker.announce("hello"))
        Utils.assert_equal("refined length: 2", Loudspeaker.length_of("hi"))
        Utils.assert_equal(300, Loudspeaker.seconds_in(5))
        Utils.assert_equal("HEY!", Loudspeaker.via_send("hey"))
        Utils.assert_equal(%w[A! B!], Loudspeaker.via_symbol(%w[a b]))
        Utils.assert(Loudspeaker.responds?("hey"))
        Utils.assert_equal([IntegerMinutes, StringShout].sort_by(&:name), Loudspeaker.active.sort_by(&:name))
        puts "Loudspeaker.announce(\"hello\") = #{Loudspeaker.announce('hello')}"
        puts "Loudspeaker.seconds_in(5) = #{Loudspeaker.seconds_in(5)}"

        Utils.header("Refinements are lexically scoped")

        # Activation depends on *where the code is written*, not on who calls
        # it. Bystander lives in the same file and runs after Loudspeaker, but
        # its body never said `using`, so it fails.
        Utils.assert_raises(NoMethodError) { Bystander.announce("hi") }

        # And after all that, String did not gain the method globally:
        # no other file, gem or test can be affected.
        Utils.assert_equal(false, "".respond_to?(:shout))
        Utils.assert_equal(false, String.method_defined?(:shout))
        Utils.assert_equal(0, "".length) # the original length is untouched
        Utils.assert_equal(false, 5.respond_to?(:minutes))
        puts "after the lesson, \"\".respond_to?(:shout) = #{''.respond_to?(:shout)}"

        Utils.header("Why not just reopen the class?")

        # `class String; def shout; end; end` would change *every* string in
        # the process, including inside libraries that may already define
        # their own `shout` differently. Refinements keep the change visible
        # only to the code that asked for it, and the patch is easy to find:
        # look for `using` at the top of the file.
        # A refinement module can be inspected: each `refine` block creates a
        # Refinement object that knows which class it targets.
        Utils.assert_equal([String], StringShout.refinements.map(&:target))
        Utils.assert_equal(Refinement, StringShout.refinements.first.class)
        Utils.assert_equal([], Module.used_modules) # nothing active in `run`
      end
    end
  end
end
