# frozen_string_literal: true

require "minitest/autorun"
require_relative "../src/main"

# Runs every registered lesson. A lesson fails when one of its assertions
# (`Utils.assert_equal`, `Utils.assert`, ...) raises.
class LessonsTest < Minitest::Test
  CLASSES.each do |number, lesson|
    define_method(format("test_class_%02d_%s", number, lesson.name.split("::").last)) do
      capture_io { lesson.run }
    end
  end

  def test_every_lesson_is_registered_in_order
    assert_equal (1..CLASSES.size).to_a, CLASSES.keys
  end
end
