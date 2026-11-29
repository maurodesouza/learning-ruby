# frozen_string_literal: true

module Exercises
  # Counts how many times each word appears in a text file.
  module CountWords
    FILE_PATH = File.expand_path("../assets/random-text.txt", __dir__)

    # Lowercases the word and drops punctuation, so "Lorem," and "lorem" are
    # the same word. `[[:punct:]]` is a POSIX bracket expression.
    def self.normalize(word) = word.downcase.gsub(/[[:punct:]]/, "")

    # `lines` is anything that yields lines: an Array, or File.foreach.
    # `tally` builds { element => count }, Ruby's answer to the HashMap
    # entry API.
    def self.count(lines)
      lines.flat_map(&:split).map { normalize(it) }.reject(&:empty?).tally
    end

    # Most frequent first; ties are ordered by the word to keep the output
    # stable.
    def self.ranking(counter) = counter.sort_by { |word, total| [-total, word] }

    def self.run(path = FILE_PATH)
      # File.foreach reads one line at a time (like BufReader::lines), without
      # loading the whole file into memory. Without a block it returns an
      # Enumerator, which `count` iterates.
      counter = count(File.foreach(path))

      ranking(counter).each { |word, total| puts "#{word}: #{total}" }
    rescue Errno::ENOENT => e
      warn "An Error occurred: #{e.message}"
    end
  end
end
