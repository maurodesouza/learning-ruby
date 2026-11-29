# frozen_string_literal: true

module Classes
  module Mixins
    # Class 26: prepend.
    #
    # `include` puts a module *after* the class in the method lookup chain, so
    # the class's own methods win. `prepend` puts it *before*, so the module's
    # methods run first and can wrap the class's methods by calling `super`,
    # like a decorator or middleware.
    module Prepend
      # Wraps every call to `fetch` with a log line.
      module Logging
        def fetch(key)
          log << "fetch(#{key.inspect}) start"
          result = super # calls the class's own fetch
          log << "fetch(#{key.inspect}) => #{result.inspect}"
          result
        end
      end

      # Caches results per key: the slow method runs once per key.
      module Memoize
        def fetch(key)
          @cache ||= {}
          return @cache[key] if @cache.key?(key)

          @cache[key] = super
        end
      end

      class Repository
        prepend Memoize
        prepend Logging # prepended last => runs first

        attr_reader :log, :hits

        def initialize
          @log = []
          @hits = 0
        end

        def fetch(key)
          @hits += 1 # pretend this is a slow database query
          key.to_s.upcase
        end
      end

      # The same kind of module, but included: the class method shadows it.
      module Loud
        def speak = "MODULE"
      end

      class Included
        include Loud
        def speak = "class"
      end

      class Prepended
        prepend Loud
        def speak = "class"
      end

      # The pre-Ruby-2.0 way to wrap a method: rename the original with
      # alias_method and redefine the name to call it.
      class Legacy
        def fetch(key) = key.to_s.upcase

        alias_method :fetch_without_logging, :fetch

        def fetch(key)
          "logged: #{fetch_without_logging(key)}"
        end
      end

      def self.run
        Utils.header("prepend comes BEFORE the class in ancestors")

        ancestors = Repository.ancestors.first(3)
        Utils.assert_equal([Logging, Memoize, Repository], ancestors)
        puts "Repository.ancestors.first(3) = #{ancestors.map { |m| m.name.split('::').last }.inspect}"

        # Method lookup walks that list left to right, so `repo.fetch` finds
        # Logging#fetch first; its `super` reaches Memoize#fetch, whose `super`
        # reaches the original Repository#fetch.
        Utils.assert_equal(Logging, Repository.instance_method(:fetch).owner)

        Utils.header("Wrapping methods with super: logging + memoization")

        repo = Repository.new
        Utils.assert_equal("BOOK", repo.fetch(:book))
        Utils.assert_equal("BOOK", repo.fetch(:book)) # served from the cache
        Utils.assert_equal("PEN", repo.fetch(:pen))
        Utils.assert_equal(2, repo.hits) # the "slow" body ran only twice
        Utils.assert_equal(6, repo.log.size) # but every call was logged
        Utils.assert_equal("fetch(:book) start", repo.log.first)
        puts "3 calls, #{repo.hits} real fetches; log:"
        repo.log.each { |line| puts "  #{line}" }

        # The class itself didn't change: its code knows nothing about
        # logging or caching. We can still reach the original method.
        original = Repository.instance_method(:fetch).super_method.super_method
        Utils.assert_equal(Repository, original.owner)

        Utils.header("include vs prepend: who wins?")

        # Included: [Included, Loud, ...] -> the class's method is found first.
        Utils.assert_equal("class", Included.new.speak)
        Utils.assert_equal([Included, Loud], Included.ancestors.first(2))
        # Prepended: [Loud, Prepended, ...] -> the module's method wins.
        Utils.assert_equal("MODULE", Prepended.new.speak)
        Utils.assert_equal([Loud, Prepended], Prepended.ancestors.first(2))
        puts "include => #{Included.new.speak.inspect}, prepend => #{Prepended.new.speak.inspect}"

        # Both still count as "is a" for type checks.
        Utils.assert(Included.new.is_a?(Loud))
        Utils.assert(Prepended.new.is_a?(Loud))

        Utils.header("The old way: alias_method chains")

        # Before prepend existed, wrapping meant keeping a copy of the old
        # method under a new name. It works, but pollutes the class with
        # extra public methods and breaks if two libraries pick the same alias.
        legacy = Legacy.new
        Utils.assert_equal("logged: BOOK", legacy.fetch(:book))
        Utils.assert_equal("BOOK", legacy.fetch_without_logging(:book))
        Utils.assert(legacy.respond_to?(:fetch_without_logging)) # the leftover
        puts "alias_method chain: #{legacy.fetch(:book)}"
      end
    end
  end
end
