# frozen_string_literal: true

module Classes
  module Mixins
    # Class 25: Comparable and Enumerable.
    #
    # The two most useful built-in mixins. Each asks you for ONE method and
    # gives you dozens in return, like implementing `Ord` or `Iterator` in
    # Rust and getting all the provided methods for free.
    module ComparableAndEnumerable
      # Comparable needs `<=>` (the "spaceship"): return -1, 0 or 1 (or nil
      # when the values can't be compared), like Rust's `Ordering`.
      class Version
        include Comparable

        attr_reader :major, :minor

        def initialize(text)
          @major, @minor = text.split(".").map(&:to_i)
        end

        def <=>(other)
          return nil unless other.is_a?(Version)

          [major, minor] <=> [other.major, other.minor] # arrays compare element-wise
        end

        def to_s = "#{major}.#{minor}"
      end

      # Enumerable needs `each`, yielding every element.
      class Playlist
        include Enumerable

        def initialize(*songs)
          @songs = songs
        end

        def each
          # Without a block, return an Enumerator (like Array#each does), so
          # callers can use `next`, `with_index`, etc.
          return enum_for(:each) unless block_given?

          @songs.each { |song| yield song }
          self
        end
      end

      def self.run
        Utils.header("Comparable: define <=>, get the rest")

        v1_9 = Version.new("1.9")
        v1_10 = Version.new("1.10")
        v2_0 = Version.new("2.0")

        # <, <=, ==, >, >= all come from Comparable, built on <=>.
        # (Note 1.10 > 1.9 numerically, unlike a string comparison.)
        Utils.assert(v1_10 > v1_9)
        Utils.assert(v1_9 < v2_0)
        Utils.assert(Version.new("1.9") == v1_9) # == also comes from <=>
        Utils.assert_equal(false, "1.10" > "1.9") # the string trap we avoided
        puts "1.10 > 1.9 ? #{v1_10 > v1_9}"

        # between? and clamp, too.
        Utils.assert(v1_10.between?(v1_9, v2_0))
        Utils.assert_equal(v2_0, Version.new("3.1").clamp(v1_9, v2_0))
        Utils.assert_equal(v1_10, v1_10.clamp(v1_9, v2_0))

        # sort, min and max (from Array) use <=> as well.
        versions = [v2_0, v1_9, v1_10]
        Utils.assert_equal(%w[1.9 1.10 2.0], versions.sort.map(&:to_s))
        Utils.assert_equal(v1_9, versions.min)
        Utils.assert_equal(v2_0, versions.max)
        puts "sorted versions: #{versions.sort.map(&:to_s).inspect}"

        # Comparing with something unrelated: <=> returns nil, so == is
        # false and the ordering operators raise ArgumentError.
        Utils.assert_equal(false, v1_9 == "1.9")
        # v1_9 < "2.0" # ArgumentError: comparison of Version with String failed
        Utils.assert_raises(ArgumentError) { v1_9 < "2.0" }

        Utils.header("Enumerable: define each, get the rest")

        playlist = Playlist.new("Intro", "Bohemian", "Abba", "Zeppelin", "Coda")

        # map, select, reject, sort, include?, count... all built on each.
        Utils.assert_equal([5, 8, 4, 8, 4], playlist.map(&:length))
        Utils.assert_equal(%w[Abba Coda], playlist.select { |s| s.length == 4 })
        Utils.assert_equal(%w[Abba Bohemian Coda Intro Zeppelin], playlist.sort)
        Utils.assert(playlist.include?("Abba"))
        Utils.assert_equal(false, playlist.include?("Silence"))
        puts "playlist.sort = #{playlist.sort.inspect}"

        # min_by / max_by / sort_by take a key, like Rust's `min_by_key`.
        Utils.assert_equal("Abba", playlist.min_by(&:length))
        Utils.assert_equal("Bohemian", playlist.max_by(&:length)) # first of the ties

        # reduce (a.k.a. inject) folds the elements into one value.
        Utils.assert_equal(29, playlist.reduce(0) { |sum, s| sum + s.length })

        # to_a, first, each_slice, each_with_index...
        Utils.assert_equal(5, playlist.to_a.size)
        Utils.assert_equal("Intro", playlist.first)
        Utils.assert_equal(%w[Intro Bohemian], playlist.first(2))
        Utils.assert_equal([%w[Intro Bohemian], %w[Abba Zeppelin], %w[Coda]], playlist.each_slice(2).to_a)
        puts "each_slice(2) = #{playlist.each_slice(2).to_a.inspect}"

        # lazy too: here `upcase` runs only on the first two matches.
        calls = 0
        shouted = playlist.lazy.map { |s| calls += 1; s.upcase }.first(2)
        Utils.assert_equal(%w[INTRO BOHEMIAN], shouted)
        Utils.assert_equal(2, calls)

        Utils.header("each without a block returns an Enumerator")

        # Thanks to `enum_for`, external iteration and chaining just work.
        enum = playlist.each
        Utils.assert_equal(Enumerator, enum.class)
        Utils.assert_equal("Intro", enum.next)
        Utils.assert_equal("Bohemian", enum.next)
        numbered = playlist.each.with_index(1).map { |song, i| "#{i}. #{song}" }
        Utils.assert_equal("5. Coda", numbered.last)

        # Playlist is now Enumerable for type checks as well.
        Utils.assert(playlist.is_a?(Enumerable))
        Utils.assert(Playlist.ancestors.include?(Enumerable))
      end
    end
  end
end
