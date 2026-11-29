# frozen_string_literal: true

# Tiny assertion helpers, the Ruby version of Rust's `assert!` / `assert_eq!`.
#
# Lessons use them to *prove* what the comments say: if `ruby src/main.rb`
# finishes without an error, every assumption in the lesson is true.
module Utils
  class AssertionError < StandardError; end

  # Raises unless `expected == actual`, like `assert_eq!(expected, actual)`.
  def self.assert_equal(expected, actual, message = nil)
    return true if expected == actual

    raise AssertionError, message || "expected #{expected.inspect}, got #{actual.inspect}"
  end

  # Raises unless the condition is truthy, like `assert!(condition)`.
  def self.assert(condition, message = nil)
    return true if condition

    raise AssertionError, message || "expected a truthy value, got #{condition.inspect}"
  end

  # Runs the block and raises unless it raised `error_class` (or a subclass).
  # Returns the rescued error so the lesson can inspect its message.
  def self.assert_raises(error_class = StandardError)
    yield
  rescue error_class => e
    e
  else
    raise AssertionError, "expected #{error_class} to be raised, but nothing was raised"
  end
end
