# frozen_string_literal: true

# The Ruby version of learning-rust's src/modules/fruit/mod.rs.
#
# In Rust a file IS a module. In Ruby a file is just code: the `module Fruit`
# line is what creates the namespace, and `require_relative` is what loads the
# other files. By convention the file layout mirrors the constant names
# (Fruit -> fruit.rb, Fruit::Apple -> fruit/apple.rb), like Zeitwerk expects.
module Fruit
  SEASON = "all year"

  # A private constant can be used inside Fruit, but `Fruit::RECIPE` from the
  # outside raises NameError (like a non-`pub` item in Rust).
  RECIPE = "fruit salad"
  private_constant :RECIPE

  def self.fruit_module = "Fruits module!!"

  def self.recipe = RECIPE

  # Loading the children from the parent file means one require gives you
  # the whole namespace.
  def self.all = [Apple, Orange]
end

require_relative "fruit/apple"
require_relative "fruit/orange"
