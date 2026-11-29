# frozen_string_literal: true

module Classes
  module Blocks
    # Class 18: blocks and yield.
    #
    # A block is a chunk of code passed to a method call, a bit like passing a
    # closure (`|x| x * 2` in Rust, `x => x * 2` in JS) as the last argument.
    # The difference: every method can receive one implicit block, without
    # declaring it in its parameter list, and runs it with `yield`.
    module BlocksAndYield
      def self.run
        Utils.header("Two syntaxes: { } and do/end")

        # `{ ... }` is the convention for one-liners, `do ... end` for multi-line
        # blocks. Both create the same kind of block...
        braces = [1, 2, 3].map { |n| n * 2 }
        do_end = [1, 2, 3].map do |n|
          n * 2
        end
        Utils.assert_equal(braces, do_end)
        puts "map with braces and with do/end: #{braces.inspect}"

        # ...but they differ in precedence. `{ }` binds to the closest method
        # call (`map`), while `do/end` binds to the outermost one (`who_got_it`)
        # when parentheses are omitted.
        tight = who_got_it [1, 2].map { |n| n * 10 }
        loose = who_got_it [1, 2].map do |n|
          n * 10
        end
        Utils.assert_equal([10, 20], tight) # map got the block
        Utils.assert_equal(:who_got_it_got_the_block, loose) # map got none
        puts "{ } went to map: #{tight.inspect}; do/end went to: #{loose.inspect}"

        Utils.header("yield and block_given?")

        # `yield` calls the block passed to the current method, passing values
        # to it and getting back the block's value.
        Utils.assert_equal(6, twice(3) { |n| n * 2 })

        # Calling yield without a block raises LocalJumpError, so methods that
        # make the block optional check `block_given?` first.
        # twice_strict(1) # LocalJumpError: no block given (yield)
        Utils.assert_raises(LocalJumpError) { twice_strict(1) }
        Utils.assert_equal(1, twice(1)) # no block: falls back to the value
        puts "twice(3) { |n| n * 2 } = #{twice(3) { |n| n * 2 }}"

        # A method can yield many times; this is how `each` is built.
        collected = []
        count_to(3) { |n| collected << n }
        Utils.assert_equal([1, 2, 3], collected)

        Utils.header("Block arguments")

        # Blocks are lenient with arguments: missing ones become nil, extra
        # ones are dropped (no arity error like a Rust closure would give).
        Utils.assert_equal([1, nil], yield_values(1) { |a, b| [a, b] })
        Utils.assert_equal(1, yield_values(1, 2, 3) { |a| a })

        # A block with several parameters that receives a single array
        # destructures it automatically. This is why `|key, value|` works on
        # hashes: each entry is yielded as a [key, value] pair.
        pairs = { a: 1, b: 2 }.map { |key, value| "#{key}=#{value}" }
        Utils.assert_equal(%w[a=1 b=2], pairs)

        # Nested destructuring uses parentheses, like a Rust tuple pattern.
        rows = [[1, [2, 3]], [4, [5, 6]]]
        sums = rows.map { |a, (b, c)| a + b + c }
        Utils.assert_equal([6, 15], sums)

        # Splat, keyword and block-local (`; tmp`) parameters also work.
        Utils.assert_equal([1, [2, 3]], yield_values(1, 2, 3) { |first, *rest| [first, rest] })
        outer = "untouched"
        [1].each { |_n; outer| outer = "shadowed" }
        Utils.assert_equal("untouched", outer)

        Utils.header("Block return values and next")

        # The value of a block is its last expression; there's no `return`
        # needed (and `return` would return from the *enclosing method*).
        Utils.assert_equal([true, false], [2, 3].map { |n| n.even? })

        # `next` ends the current block call early, like `continue` in a loop,
        # and `next value` makes `value` the block's result.
        labels = [1, 2, 3].map do |n|
          next "skip" if n == 2

          "n#{n}"
        end
        Utils.assert_equal(%w[n1 skip n3], labels)
        puts "next as early return: #{labels.inspect}"

        # `break` instead stops the whole method that received the block, and
        # `break value` becomes that method's return value.
        found = [5, 8, 11].each { |n| break n if n.even? }
        Utils.assert_equal(8, found)

        Utils.header("Numbered parameters: _1 and it")

        # For tiny blocks you can skip naming the parameter: `_1`, `_2`, ...
        # refer to the positional arguments.
        Utils.assert_equal([2, 4], [1, 2].map { _1 * 2 })
        Utils.assert_equal([3, 7], [[1, 2], [3, 4]].map { _1 + _2 })

        # Ruby 3.4+ adds `it`, a readable alias for the single argument.
        # Unlike `_1`, `it` never destructures: it is the whole element.
        Utils.assert_equal(%w[A B], %w[a b].map { it.upcase })
        # (`_1` alone behaves the same; it only destructures when `_2` is used.)
        Utils.assert_equal([[1, 2]], [[1, 2]].map { it })
        Utils.assert_equal([[1, 2]], [[1, 2]].map { _1 })
        puts "%w[a b].map { it.upcase } = #{%w[a b].map { it.upcase }.inspect}"
      end

      # Returns its argument, or a marker if the block was given to it.
      # (`&block` names the block explicitly; see the Procs lesson.)
      def self.who_got_it(value, &block)
        block ? :who_got_it_got_the_block : value
      end

      def self.twice(value)
        return value unless block_given?

        yield(yield(value) / 2)
      end

      def self.twice_strict(value)
        yield value
      end

      def self.count_to(limit)
        1.upto(limit) { |n| yield n }
      end

      def self.yield_values(*values)
        yield(*values)
      end
    end
  end
end
