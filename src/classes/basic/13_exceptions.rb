# frozen_string_literal: true

module Classes
  module Basic
    # Class 13: exceptions.
    #
    # Rust returns `Result` and makes you handle it; Ruby (like JS) raises
    # exceptions that unwind the stack until something rescues them.
    # `begin/rescue/ensure` is Ruby's `try/catch/finally`.
    module Exceptions
      # Custom errors inherit from StandardError (never from Exception, see
      # below) and can carry extra data for whoever rescues them.
      class ValidationError < StandardError
        attr_reader :field

        def initialize(field, message = "#{field} is invalid")
          @field = field
          super(message)
        end
      end

      # A tiny hierarchy lets callers rescue broadly or precisely.
      class PaymentError < StandardError; end
      class CardDeclined < PaymentError; end

      def self.run
        Utils.header("begin / rescue / else / ensure")

        # `else` runs only if nothing was raised; `ensure` ALWAYS runs.
        trace = []
        begin
          trace << :begin
          raise ArgumentError, "bad"
        rescue ArgumentError => e # `=> e` binds the exception object
          trace << :"rescue #{e.message}"
        else
          trace << :else
        ensure
          trace << :ensure
        end
        Utils.assert_equal([:begin, :"rescue bad", :ensure], trace)

        trace = []
        begin
          trace << :begin
        rescue StandardError
          trace << :rescue
        else
          trace << :else
        ensure
          trace << :ensure
        end
        Utils.assert_equal(%i[begin else ensure], trace)
        puts "happy path trace: #{trace.inspect}"

        # `begin` is an expression: it returns the begin or rescue value.
        number = begin
          Integer("oops")
        rescue ArgumentError
          0
        end
        Utils.assert_equal(0, number)

        Utils.header("Rescuing specific classes")

        # Clauses are checked top to bottom; a clause can list several
        # classes. Rescuing a parent class catches its subclasses too.
        handle = lambda do |error|
          raise error
        rescue ZeroDivisionError, TypeError
          :math_or_type
        rescue PaymentError => e
          :"payment (#{e.class.name.split("::").last})"
        end
        Utils.assert_equal(:math_or_type, handle.(ZeroDivisionError.new))
        Utils.assert_equal(:math_or_type, handle.(TypeError.new))
        Utils.assert_equal(:"payment (CardDeclined)", handle.(CardDeclined.new))
        # Anything not listed keeps propagating.
        Utils.assert_raises(KeyError) { handle.(KeyError.new) }

        Utils.header("The hierarchy: StandardError vs Exception")

        # Exception is the root. Errors your program should handle are under
        # StandardError; things like Interrupt (Ctrl-C), SystemExit (`exit`)
        # and NoMemoryError are NOT. That's why a bare `rescue` (or
        # `rescue => e`) only catches StandardError: rescuing Exception would
        # swallow Ctrl-C and `exit`.
        Utils.assert(ZeroDivisionError.ancestors.include?(StandardError))
        Utils.assert_equal(false, Interrupt.ancestors.include?(StandardError))
        # `A < B` asks "is A a subclass of B?"; nil means "not related at all".
        Utils.assert_equal(nil, SystemExit < StandardError)
        Utils.assert(SystemExit < Exception)
        caught = begin
          raise "a bare raise with a string makes a RuntimeError"
        rescue => e # same as `rescue StandardError => e`
          e.class
        end
        Utils.assert_equal(RuntimeError, caught)
        Utils.assert_raises(SystemExit) do
          begin
            exit(1)
          rescue StandardError
            :not_reached
          end
        end

        Utils.header("Custom errors, re-raise and cause")

        error = Utils.assert_raises(ValidationError) { raise ValidationError, :email }
        Utils.assert_equal(:email, error.field)
        Utils.assert_equal("email is invalid", error.message)
        puts "custom error: #{error.class.name.split("::").last} on #{error.field}"

        # A bare `raise` inside rescue re-raises the current exception.
        log = []
        Utils.assert_raises(ValidationError) do
          begin
            raise ValidationError, :name
          rescue ValidationError
            log << :logged
            raise
          end
        end
        Utils.assert_equal([:logged], log)

        # Raising inside a rescue records the original as `cause`, so the
        # low-level reason isn't lost when you wrap it in a domain error.
        wrapped = Utils.assert_raises(PaymentError) do
          begin
            1 / 0
          rescue ZeroDivisionError
            raise PaymentError, "could not compute total"
          end
        end
        Utils.assert_equal(ZeroDivisionError, wrapped.cause.class)

        Utils.header("retry")

        # `retry` re-runs the begin block. Always cap the attempts!
        attempts = 0
        result = begin
          attempts += 1
          raise IOError, "flaky" if attempts < 3

          "succeeded after #{attempts} attempts"
        rescue IOError
          retry if attempts < 5
          "gave up"
        end
        Utils.assert_equal("succeeded after 3 attempts", result)
        puts result

        Utils.header("Method-level rescue and ensure")

        # A method (or do...end block) body acts as an implicit `begin`.
        Utils.assert_equal(:fallback, safe_parse("x"))
        Utils.assert_equal(12, safe_parse("12"))

        # `ensure` runs even when the method returns early. Its own value is
        # ignored: the method returns what `return` said.
        trace = []
        Utils.assert_equal(:early, early_return(trace, leave_early: true))
        Utils.assert_equal(%i[body ensure], trace)
        trace = []
        Utils.assert_equal(:late, early_return(trace, leave_early: false))
        Utils.assert_equal(%i[body late ensure], trace)
        puts "ensure ran on both paths: #{trace.inspect}"
        # Caveat: a `raise` (or `return`) inside `ensure` replaces the
        # exception that was propagating, silently losing it. Keep ensure
        # blocks to simple cleanup.

        Utils.header("catch / throw is not about errors")

        # `throw` jumps to the matching `catch` with a value: a non-local
        # exit for control flow (e.g. leaving nested loops), not an error.
        found = catch(:found) do
          [[1, 2], [3, 4]].each do |row|
            row.each { |n| throw :found, n if n > 2 }
          end
          nil
        end
        Utils.assert_equal(3, found)

        Utils.header("Avoiding exceptions")

        # Some conversions can return nil instead of raising.
        Utils.assert_equal(nil, Integer("x", exception: false))
        Utils.assert_equal(42, Integer("42", exception: false))
        Utils.assert_raises(ArgumentError) { Integer("x") }
      end

      def self.safe_parse(text)
        Integer(text)
      rescue ArgumentError
        :fallback
      end

      def self.early_return(trace, leave_early:)
        trace << :body
        return :early if leave_early

        trace << :late
        :late
      ensure
        trace << :ensure
      end
    end
  end
end
