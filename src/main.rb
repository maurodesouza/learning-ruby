# frozen_string_literal: true

require_relative "utils/assert"
require_relative "utils/log"

require_relative "classes/basic/1_variables_and_constants"

CURRENT_CLASS = 1

# Class number => lesson module. Every lesson module responds to `run`.
CLASSES = {
  1 => Classes::Basic::VariablesAndConstants,
}.freeze

def main(current = CURRENT_CLASS)
  lesson = CLASSES[current]

  return puts("Hello!") unless lesson

  lesson.run
end

# `ruby src/main.rb` runs CURRENT_CLASS, `ruby src/main.rb 5` runs class 5.
# The guard keeps `require_relative "../src/main"` (used by the tests) from
# running anything.
main(ARGV.first ? Integer(ARGV.first) : CURRENT_CLASS) if __FILE__ == $PROGRAM_NAME
