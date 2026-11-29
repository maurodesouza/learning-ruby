# frozen_string_literal: true

module Utils
  # Prints a section header, so the output of a lesson is easy to follow.
  def self.header(title)
    puts
    puts "== #{title} =="
  end
end
