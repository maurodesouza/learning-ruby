# frozen_string_literal: true

# Fruit::Apple, written in the nested (lexical) style: inside the body, the
# constants of Fruit (like SEASON) are visible without a prefix.
module Fruit
  class Apple
    COLOR = "red"

    def self.apple = "Apple!!"

    def self.season = SEASON # found through the lexical scope (Fruit)
  end
end
