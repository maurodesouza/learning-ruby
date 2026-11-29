# frozen_string_literal: true

module Exercises
  # Factorial: n! = 1 * 2 * ... * n, solved in as many Ruby ways as possible.
  module Factorial
    FACTORIAL = 5

    # `while` loop, the imperative way.
    def self.with_while(n)
      amount = 1

      while n > 1
        amount *= n
        n -= 1
      end

      amount
    end

    # Iterating a range with `each`.
    def self.with_each(n)
      amount = 1
      (1..n).each { |number| amount *= number }
      amount
    end

    # `reduce(:*)` sends `*` between every element. `reduce(1, :*)` gives 0! = 1
    # (an empty range has nothing to reduce, so the initial value is returned).
    def self.with_reduce(n) = (1..n).reduce(1, :*)

    # `inject` is just another name for `reduce`, here with a block.
    def self.with_inject(n) = (1..n).inject(1) { |acc, number| acc * number }

    def self.recursive(n) = n.zero? ? 1 : n * recursive(n - 1)

    # Pattern matching on the value (class 11).
    def self.with_case(n)
      case n
      in 0 then 1
      in Integer if n.positive? then n * with_case(n - 1)
      end
    end

    STRATEGIES = %i[with_while with_each with_reduce with_inject recursive with_case].freeze

    def self.run
      STRATEGIES.each do |strategy|
        puts "#{strategy}(#{FACTORIAL}) = #{public_send(strategy, FACTORIAL)}"
      end

      # Integers never overflow in Ruby, so big factorials just work.
      puts "with_reduce(25) = #{with_reduce(25)}"
    end
  end
end
