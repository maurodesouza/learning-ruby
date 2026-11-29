# frozen_string_literal: true

module Exercises
  # The classic: guess a random number between 1 and 100.
  module GuessTheNumber
    RANGE = (1..100)

    # Compares a guess with the secret: :correct, :less or :more (the secret
    # is less / more than the guess).
    def self.hint(guess, secret)
      case guess <=> secret
      in 0 then :correct
      in 1 then :less
      in -1 then :more
      end
    end

    def self.run(input: $stdin, secret: rand(RANGE))
      puts "Guess the number\nIt is between #{RANGE.min} and #{RANGE.max}!"

      tries = 0

      loop do
        line = input.gets
        break puts("\nBye! The number was #{secret}") if line.nil?

        typed = line.strip
        print "\e[H\e[2J" if $stdout.tty? # clear the terminal

        # Integer() raises on junk ("abc", "1.5"); with exception: false it
        # returns nil instead, so no begin/rescue is needed.
        number = Integer(typed, exception: false)

        unless number
          puts "It wasn't possible to parse '#{typed}' to a number.\nPlease, type a valid number."
          next
        end

        tries += 1

        case hint(number, secret)
        when :correct
          puts "🎉🎉🎉 You found it! Total tries: #{tries}"
          break
        when :less
          puts "Your last try was #{number}. Total tries: #{tries}\nThe correct number is less than #{number}"
        when :more
          puts "Your last try was #{number}. Total tries: #{tries}\nThe correct number is more than #{number}"
        end
      end
    end
  end
end
