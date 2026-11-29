# frozen_string_literal: true

require_relative "factorial"
require_relative "prime_numbers"
require_relative "catch_typed_words"
require_relative "count_words"
require_relative "guess_the_number"

module Exercises
  # Picks the exercise to run when CURRENT_CLASS (src/main.rb) is not a class.
  module Index
    CURRENT_EXERCISE = "guess the number"

    EXERCISES = {
      "factorial" => Factorial,
      "prime numbers" => PrimeNumbers,
      "catch typed words" => CatchTypedWords,
      "count words" => CountWords,
      "guess the number" => GuessTheNumber,
    }.freeze

    def self.run(name = CURRENT_EXERCISE)
      exercise = EXERCISES[name]

      return puts("Hello!") unless exercise

      exercise.run
    end
  end
end
