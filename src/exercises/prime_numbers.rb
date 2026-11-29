# frozen_string_literal: true

module Exercises
  # Prime numbers up to NUMBER, from the naive check to the sieve of
  # Eratosthenes.
  #
  # Ruby also ships a `prime` gem (`require "prime"; Prime.first(5)`), but it is
  # a bundled gem, not part of the core, and writing it by hand is the point.
  module PrimeNumbers
    NUMBER = 100

    # Trial division: a number is prime when no divisor up to its square root
    # divides it. `Integer.sqrt` is the integer square root (Rust's isqrt).
    def self.prime_with_none?(number)
      return false if number < 2

      (2..Integer.sqrt(number)).none? { |divisor| (number % divisor).zero? }
    end

    # Same check, written with `all?`...
    def self.prime_with_all?(number)
      number >= 2 && (2..Integer.sqrt(number)).all? { |divisor| number % divisor != 0 }
    end

    # ... and with `any?` (prime = it is NOT true that any divisor works).
    def self.prime_with_any?(number)
      number >= 2 && !(2..Integer.sqrt(number)).any? { |divisor| (number % divisor).zero? }
    end

    def self.until_with(value, check) = (2..value).select { |number| public_send(check, number) }

    # Sieve of Eratosthenes: start assuming everything is prime, then cross
    # out the multiples of every prime found, starting at its square.
    def self.sieve(value)
      return [] if value < 2

      primes = Array.new(value + 1, true)
      primes[0] = primes[1] = false

      (2..Integer.sqrt(value)).each do |number|
        next unless primes[number]

        (number * number).step(value, number) { |multiple| primes[multiple] = false }
      end

      primes.each_index.select { |index| primes[index] }
    end

    CHECKS = %i[prime_with_none? prime_with_all? prime_with_any?].freeze

    def self.run
      CHECKS.each do |check|
        puts "#{check}: the prime numbers until #{NUMBER} are: #{until_with(NUMBER, check)}"
      end

      puts "sieve: the prime numbers until #{NUMBER} are: #{sieve(NUMBER)}"
      puts "sieve(1) = #{sieve(1)} (there are no prime numbers less than 2)"
    end
  end
end
