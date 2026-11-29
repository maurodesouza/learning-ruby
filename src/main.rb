# frozen_string_literal: true

require_relative "utils/assert"
require_relative "utils/log"
require_relative "exercises/index"

require_relative "classes/basic/1_variables_and_constants"
require_relative "classes/basic/2_scopes"
require_relative "classes/basic/3_scalar_types"
require_relative "classes/basic/4_strings_and_symbols"
require_relative "classes/basic/5_arrays"
require_relative "classes/basic/6_hashes"
require_relative "classes/basic/7_ranges"
require_relative "classes/basic/8_objects_and_references"
require_relative "classes/basic/9_methods"
require_relative "classes/basic/10_flow_control"
require_relative "classes/basic/11_pattern_matching"
require_relative "classes/basic/12_iterators"
require_relative "classes/basic/13_exceptions"
require_relative "classes/basic/14_classes"
require_relative "classes/basic/15_inheritance"
require_relative "classes/basic/16_modules"
require_relative "classes/basic/17_struct_and_data"
require_relative "classes/blocks/blocks_and_yield"
require_relative "classes/blocks/procs"
require_relative "classes/blocks/lambdas"
require_relative "classes/blocks/closures"
require_relative "classes/blocks/method_objects"
require_relative "classes/blocks/enumerators"
require_relative "classes/mixins/include_and_extend"
require_relative "classes/mixins/comparable_and_enumerable"
require_relative "classes/mixins/prepend"
require_relative "classes/mixins/refinements"
require_relative "classes/metaprogramming/open_classes"
require_relative "classes/metaprogramming/send_and_introspection"
require_relative "classes/metaprogramming/define_method"
require_relative "classes/metaprogramming/method_missing"
require_relative "classes/metaprogramming/eval_family"
require_relative "classes/metaprogramming/singleton_and_hooks"
require_relative "classes/concurrency/threads"
require_relative "classes/concurrency/mutex"
require_relative "classes/concurrency/queue"
require_relative "classes/concurrency/condition_variable"
require_relative "classes/concurrency/fibers"
require_relative "classes/concurrency/ractors"

CURRENT_CLASS = 39

# Class number => lesson module. Every lesson module responds to `run`.
CLASSES = {
  1 => Classes::Basic::VariablesAndConstants,
  2 => Classes::Basic::Scopes,
  3 => Classes::Basic::ScalarTypes,
  4 => Classes::Basic::StringsAndSymbols,
  5 => Classes::Basic::Arrays,
  6 => Classes::Basic::Hashes,
  7 => Classes::Basic::Ranges,
  8 => Classes::Basic::ObjectsAndReferences,
  9 => Classes::Basic::Methods,
  10 => Classes::Basic::FlowControl,
  11 => Classes::Basic::PatternMatching,
  12 => Classes::Basic::Iterators,
  13 => Classes::Basic::Exceptions,
  14 => Classes::Basic::DefiningClasses,
  15 => Classes::Basic::Inheritance,
  16 => Classes::Basic::Modules,
  17 => Classes::Basic::StructAndData,
  18 => Classes::Blocks::BlocksAndYield,
  19 => Classes::Blocks::Procs,
  20 => Classes::Blocks::Lambdas,
  21 => Classes::Blocks::Closures,
  22 => Classes::Blocks::MethodObjects,
  23 => Classes::Blocks::Enumerators,
  24 => Classes::Mixins::IncludeAndExtend,
  25 => Classes::Mixins::ComparableAndEnumerable,
  26 => Classes::Mixins::Prepend,
  27 => Classes::Mixins::Refinements,
  28 => Classes::Metaprogramming::OpenClasses,
  29 => Classes::Metaprogramming::SendAndIntrospection,
  30 => Classes::Metaprogramming::DefineMethod,
  31 => Classes::Metaprogramming::MethodMissing,
  32 => Classes::Metaprogramming::EvalFamily,
  33 => Classes::Metaprogramming::SingletonAndHooks,
  34 => Classes::Concurrency::Threads,
  35 => Classes::Concurrency::Mutex,
  36 => Classes::Concurrency::Queue,
  37 => Classes::Concurrency::ConditionVariable,
  38 => Classes::Concurrency::Fibers,
  39 => Classes::Concurrency::Ractors,
}.freeze

def main(current = CURRENT_CLASS)
  lesson = CLASSES[current]

  # Any number that is not a class runs the exercises (src/exercises/index.rb).
  return Exercises::Index.run unless lesson

  lesson.run
end

# `ruby src/main.rb` runs CURRENT_CLASS, `ruby src/main.rb 5` runs class 5.
# The guard keeps `require_relative "../src/main"` (used by the tests) from
# running anything.
main(ARGV.first ? Integer(ARGV.first) : CURRENT_CLASS) if __FILE__ == $PROGRAM_NAME
