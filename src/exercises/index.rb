# frozen_string_literal: true

require_relative "factorial"

module Exercises
  # Picks the exercise to run when CURRENT_CLASS (src/main.rb) is not a class.
  module Index
    CURRENT_EXERCISE = "factorial"

    EXERCISES = {
      "factorial" => Factorial,
    }.freeze

    def self.run(name = CURRENT_EXERCISE)
      exercise = EXERCISES[name]

      return puts("Hello!") unless exercise

      exercise.run
    end
  end
end
