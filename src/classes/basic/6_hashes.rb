# frozen_string_literal: true

module Classes
  module Basic
    # Class 6: hashes.
    #
    # A Hash is Ruby's HashMap (or a JS object/Map): keys of any type mapped to
    # values. Unlike Rust's HashMap, a Ruby Hash remembers insertion order.
    module Hashes
      def self.run
        Utils.header("Literals and lookup")

        # `name: value` is shorthand for a SYMBOL key (`:name => value`).
        user = { name: "Ana", age: 30 }
        Utils.assert_equal({ :name => "Ana", :age => 30 }, user)
        Utils.assert_equal("Ana", user[:name])

        # Any other key type needs the "hash rocket" `=>`.
        scores = { "math" => 9, 42 => "answer", [1, 2] => :pair }
        Utils.assert_equal(9, scores["math"])
        Utils.assert_equal(:pair, scores[[1, 2]])

        # :name and "name" are different keys!
        Utils.assert_equal(nil, user["name"])
        puts "user = #{user.inspect}"

        Utils.header("Missing keys and fetch")

        # `[]` returns nil for a missing key (like JS's undefined)...
        Utils.assert_equal(nil, user[:email])
        # ...`fetch` raises KeyError, or uses a default / block.
        Utils.assert_raises(KeyError) { user.fetch(:email) }
        Utils.assert_equal("none", user.fetch(:email, "none"))
        Utils.assert_equal("no email", user.fetch(:email) { |key| "no #{key}" })
        Utils.assert(user.key?(:age))
        Utils.assert(user.value?("Ana"))

        Utils.header("Default values")

        # Hash.new(0): missing keys read as 0. Perfect for counting.
        counts = Hash.new(0)
        "banana".each_char { |char| counts[char] += 1 }
        Utils.assert_equal({ "b" => 1, "a" => 3, "n" => 2 }, counts)

        # The pitfall: Hash.new([]) shares ONE array as the default, and `<<`
        # mutates it without ever storing a key.
        broken = Hash.new([])
        broken[:a] << 1
        broken[:b] << 2
        Utils.assert_equal({}, broken) # no keys were added!
        Utils.assert_equal([1, 2], broken[:anything]) # the shared default

        # The fix: a block that builds and STORES a fresh value per key.
        groups = Hash.new { |hash, key| hash[key] = [] }
        groups[:a] << 1
        groups[:b] << 2
        Utils.assert_equal({ a: [1], b: [2] }, groups)

        Utils.header("Adding, deleting and order")

        order = {}
        order[:z] = 1
        order[:a] = 2
        order[:m] = 3
        Utils.assert_equal([:z, :a, :m], order.keys) # insertion order kept
        Utils.assert_equal(2, order.delete(:a)) # returns the removed value
        Utils.assert_equal(nil, order.delete(:nope))
        Utils.assert_equal([[:z, 1], [:m, 3]], order.to_a)
        Utils.assert_equal(order, [[:z, 1], [:m, 3]].to_h)

        Utils.header("Iterating")

        prices = { apple: 2, pear: 3, kiwi: 5 }
        lines = []
        prices.each { |fruit, price| lines << "#{fruit}: #{price}" }
        Utils.assert_equal(["apple: 2", "pear: 3", "kiwi: 5"], lines)
        Utils.assert_equal(prices.to_a, prices.each_pair.to_a)

        # `map` on a Hash yields [key, value] pairs and returns an ARRAY;
        # use `to_h` to get a hash back.
        doubled = prices.map { |fruit, price| [fruit, price * 2] }.to_h
        Utils.assert_equal({ apple: 4, pear: 6, kiwi: 10 }, doubled)
        cheap = prices.filter_map { |fruit, price| fruit if price < 4 }
        Utils.assert_equal([:apple, :pear], cheap)

        # When only keys or values change, there are dedicated methods.
        Utils.assert_equal({ apple: 20, pear: 30, kiwi: 50 }, prices.transform_values { |price| price * 10 })
        Utils.assert_equal(%w[apple pear kiwi], prices.transform_keys(&:to_s).keys)

        Utils.header("Querying")

        Utils.assert_equal({ kiwi: 5 }, prices.select { |_, price| price > 3 })
        Utils.assert_equal({ apple: 2 }, prices.reject { |_, price| price > 2 })
        Utils.assert_equal([:apple, 2], prices.min_by { |_, price| price })
        Utils.assert_equal([:kiwi, :pear, :apple], prices.sort_by { |_, price| -price }.map(&:first))
        Utils.assert_equal(10, prices.sum { |_, price| price })
        by_parity = prices.group_by { |_, price| price.even? ? :even : :odd }
        Utils.assert_equal([[:apple, 2]], by_parity[:even])

        Utils.header("Nested data and dig")

        # `dig` walks nested hashes and arrays and stops at the first nil,
        # like JS's optional chaining `config?.db?.hosts?.[0]`.
        config = { db: { hosts: ["primary", "replica"], port: 5432 } }
        Utils.assert_equal("replica", config.dig(:db, :hosts, 1))
        Utils.assert_equal(nil, config.dig(:cache, :ttl))
        # config[:cache][:ttl] # NoMethodError: undefined method '[]' for nil
        Utils.assert_raises(NoMethodError) { config[:cache][:ttl] }

        Utils.header("Merging")

        defaults = { color: "red", size: 1 }
        custom = { size: 3 }
        Utils.assert_equal({ color: "red", size: 3 }, defaults.merge(custom)) # right side wins
        # A block decides what to do with conflicting keys.
        summed = defaults.merge(custom) { |_key, old, new| old + new }
        Utils.assert_equal(4, summed[:size])
        Utils.assert_equal({ color: "red", size: 1 }, defaults) # merge is non-destructive

        Utils.header("Shorthand syntax")

        # Ruby 3.1+: `{x:, y:}` means `{x: x, y: y}`, like JS's `{ x, y }`.
        x = 1
        y = 2
        point = { x:, y: }
        Utils.assert_equal({ x: 1, y: 2 }, point)
        puts "point = #{point.inspect}"
      end
    end
  end
end
