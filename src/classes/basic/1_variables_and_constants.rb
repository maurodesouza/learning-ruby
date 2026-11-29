# frozen_string_literal: true

require "stringio"

module Classes
  module Basic
    # Class 1: variables and constants.
    #
    # Ruby has no `let` and no `mut`: a local variable is created the first time
    # you assign to it, and it can always be reassigned (even to another type).
    module VariablesAndConstants
      MAX_PLAYERS = 4 # a constant: its name starts with an uppercase letter

      def self.run
        Utils.header("Local variables")

        # A local variable starts with a lowercase letter or `_` and is born on
        # its first assignment. Names are snake_case by convention.
        my_var = 23
        Utils.assert_equal(23, my_var)

        # Every variable can be reassigned, there is nothing like Rust's `mut`.
        my_var = 5
        Utils.assert_equal(5, my_var)

        # ... even to a value of another type: variables don't have types,
        # values do.
        my_var = "now I'm a string"
        Utils.assert_equal(String, my_var.class)
        puts "my_var = #{my_var.inspect}"

        # Parallel assignment and swapping.
        a, b = 1, 2
        a, b = b, a
        Utils.assert_equal([2, 1], [a, b])

        # Reading a local variable that was never assigned is an error:
        # puts never_assigned # NameError: undefined local variable or method
        error = Utils.assert_raises(NameError) { binding.local_variable_get(:never_assigned) }
        puts "Reading an unknown local raises: #{error.class}"

        # A local assigned inside a branch that never runs still exists: the
        # parser saw the assignment, so it is defined, but its value is nil.
        ghost = 1 if false
        Utils.assert_equal(nil, ghost)

        Utils.header("Constants")

        # Constants start with an uppercase letter. SCREAMING_SNAKE_CASE is the
        # convention for values; CamelCase is used for classes and modules
        # (which are constants too!).
        Utils.assert_equal(4, MAX_PLAYERS)
        Utils.assert_equal(Module, VariablesAndConstants.class)

        # Constants can't be assigned inside a method:
        # def foo; BAR = 1; end # SyntaxError: dynamic constant assignment
        #
        # And reassigning one is allowed, but Ruby warns about it:
        #   MAX_PLAYERS = 5 # warning: already initialized constant MAX_PLAYERS
        # `const_set` does the same at runtime, so we can watch the warning.
        sandbox = Module.new
        sandbox.const_set(:LIMIT, 1)
        _, warning = capture_stderr { sandbox.const_set(:LIMIT, 2) }
        Utils.assert(warning.include?("already initialized constant"))
        Utils.assert_equal(2, sandbox::LIMIT)
        puts "Reassigning a constant only warns: #{warning[/warning: .*/]}"

        # A constant protects the *binding*, not the object. To protect the
        # object itself, freeze it.
        names = %w[ana bob].freeze
        Utils.assert(names.frozen?)
        Utils.assert_raises(FrozenError) { names << "carl" }

        Utils.header("Instance variables default to nil")

        # Instance variables (`@name`) don't need to be declared. Reading one
        # that was never assigned just returns nil (no error, no warning).
        object = Object.new
        Utils.assert_equal(nil, object.instance_variable_get(:@not_set))
        Utils.assert_equal(false, object.instance_variable_defined?(:@not_set))

        Utils.header("Checking what is defined")

        # `defined?` is a keyword that returns a description or nil.
        Utils.assert_equal("local-variable", defined?(my_var))
        Utils.assert_equal("constant", defined?(MAX_PLAYERS))
        Utils.assert_equal(nil, defined?(UNKNOWN_CONSTANT))
      end

      # Swaps $stderr for a StringIO while the block runs, returning
      # [block result, everything written to stderr].
      # Captures what the block writes to stderr. `$VERBOSE = false` keeps
      # default-level warnings on even under `ruby -W0` (which sets it to nil
      # and silences them), so the demo behaves the same with any flags.
      def self.capture_stderr
        original = $stderr
        verbose = $VERBOSE
        $VERBOSE = false
        $stderr = StringIO.new
        result = yield
        [result, $stderr.string]
      ensure
        $stderr = original
        $VERBOSE = verbose
      end
    end
  end
end
