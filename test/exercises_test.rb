# frozen_string_literal: true

require "minitest/autorun"
require_relative "../src/exercises/index"

class FactorialTest < Minitest::Test
  Exercises::Factorial::STRATEGIES.each do |strategy|
    define_method("test_#{strategy}") do
      assert_equal 1, Exercises::Factorial.public_send(strategy, 0)
      assert_equal 1, Exercises::Factorial.public_send(strategy, 1)
      assert_equal 120, Exercises::Factorial.public_send(strategy, 5)
      assert_equal 15_511_210_043_330_985_984_000_000, Exercises::Factorial.public_send(strategy, 25)
    end
  end
end
