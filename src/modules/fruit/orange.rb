# frozen_string_literal: true

# Fruit::Orange, written in the compact style. The compact style does NOT
# open Fruit lexically, so Fruit's constants need the full `Fruit::` prefix.
# (It also requires Fruit to exist already: fruit.rb is loaded first.)
class Fruit::Orange
  COLOR = "orange"

  def self.orange = "Orange!!"

  def self.season = Fruit::SEASON # a bare SEASON would raise NameError here
end
