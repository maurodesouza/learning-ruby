# frozen_string_literal: true

module Exercises
  # Reads words typed by the user until an empty line, then lists them all.
  module CatchTypedWords
    # Clears the terminal (only when we are talking to a real one).
    def self.clear_screen
      print "\e[H\e[2J" if $stdout.tty?
    end

    def self.run(input: $stdin)
      words = []

      loop do
        puts "\nType words or press enter to finish"

        # `gets` returns the line WITH its "\n", or nil at the end of the input
        # (Ctrl+D, or a closed pipe), so `&.` + `to_s` covers both cases.
        line = input.gets&.strip.to_s
        clear_screen

        break if line.empty?

        # `split` with no arguments splits on any whitespace and ignores
        # leading/trailing spaces, like Rust's `split_whitespace`.
        new_words = line.split
        words.concat(new_words)

        puts "\nAdded #{new_words.size} words. Total words: #{words.size}"
      end

      puts "\nYou typed #{words.size} words:\n\n"
      puts words
    end
  end
end
