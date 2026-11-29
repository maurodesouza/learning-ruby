# frozen_string_literal: true

require_relative "factorial"
require_relative "prime_numbers"
require_relative "catch_typed_words"
require_relative "count_words"

module Exercises
  # Picks the exercise to run when CURRENT_CLASS (src/main.rb) is not a class.
  module Index
    CURRENT_EXERCISE = "count words"

    EXERCISES = {
      "factorial" => Factorial,
      "prime numbers" => PrimeNumbers,
      "catch typed words" => CatchTypedWords,
      "count words" => CountWords,
    }.freeze

    def self.run(name = CURRENT_EXERCISE)
      exercise = EXERCISES[name]

      return puts("Hello!") unless exercise

      exercise.run
    end
  end
end
