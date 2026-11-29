# frozen_string_literal: true

require "minitest/autorun"
require "stringio"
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

class PrimeNumbersTest < Minitest::Test
  PRIMES_UNTIL_30 = [2, 3, 5, 7, 11, 13, 17, 19, 23, 29].freeze

  Exercises::PrimeNumbers::CHECKS.each do |check|
    define_method("test_#{check.to_s.delete('?')}") do
      assert_equal PRIMES_UNTIL_30, Exercises::PrimeNumbers.until_with(30, check)
      assert_equal [], Exercises::PrimeNumbers.until_with(1, check)
    end
  end

  def test_sieve
    assert_equal PRIMES_UNTIL_30, Exercises::PrimeNumbers.sieve(30)
    assert_equal 25, Exercises::PrimeNumbers.sieve(100).size
    assert_equal [], Exercises::PrimeNumbers.sieve(1)
    assert_equal [2], Exercises::PrimeNumbers.sieve(2)
  end
end

class CountWordsTest < Minitest::Test
  def test_count_normalizes_and_tallies
    lines = ["Lorem ipsum, dolor.", "lorem IPSUM lorem -- !"]

    assert_equal({ "lorem" => 3, "ipsum" => 2, "dolor" => 1 }, Exercises::CountWords.count(lines))
  end

  def test_ranking_orders_by_count_then_word
    counter = { "b" => 2, "a" => 2, "c" => 5 }

    assert_equal [["c", 5], ["a", 2], ["b", 2]], Exercises::CountWords.ranking(counter)
  end

  def test_reads_the_asset_file
    counter = Exercises::CountWords.count(File.foreach(Exercises::CountWords::FILE_PATH))

    assert_operator counter.size, :>, 0
    assert(counter.keys.none? { |word| word.match?(/[[:punct:][:upper:]]/) })
  end
end

class GuessTheNumberTest < Minitest::Test
  def test_hint
    assert_equal :correct, Exercises::GuessTheNumber.hint(42, 42)
    assert_equal :less, Exercises::GuessTheNumber.hint(50, 42)
    assert_equal :more, Exercises::GuessTheNumber.hint(10, 42)
  end

  def test_full_game_from_scripted_input
    input = StringIO.new("abc\n80\n20\n42\n")
    output, = capture_io { Exercises::GuessTheNumber.run(input:, secret: 42) }

    assert_includes output, "It wasn't possible to parse 'abc'"
    assert_includes output, "less than 80"
    assert_includes output, "more than 20"
    assert_includes output, "Total tries: 3"
  end
end
