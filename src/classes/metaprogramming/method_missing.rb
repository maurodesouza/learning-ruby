# frozen_string_literal: true

require "delegate"
require "forwardable"

module Classes
  module Metaprogramming
    # Class 31: method_missing.
    #
    # When Ruby can't find a method anywhere in the ancestors chain, it does
    # not fail right away: it calls `method_missing(name, *args)` on the
    # receiver. The default one (in BasicObject) raises NoMethodError, but you
    # can override it to answer messages nobody defined. JS has a cousin in
    # `Proxy`'s `get` trap; Rust has nothing comparable at runtime.
    module MethodMissing
      # Handles `shout_<word>` without defining any method... but forgets
      # respond_to_missing?, so introspection lies about it.
      class Sloppy
        def method_missing(name, *args)
          return name.to_s.delete_prefix("shout_").upcase if name.start_with?("shout_")

          super # anything else: let BasicObject raise NoMethodError
        end
      end

      # Same behavior, done right: method_missing and respond_to_missing?
      # always come in pairs.
      class Polite
        def method_missing(name, *args)
          return name.to_s.delete_prefix("shout_").upcase if name.start_with?("shout_")

          super
        end

        def respond_to_missing?(name, include_private = false)
          name.start_with?("shout_") || super
        end
      end

      # A proxy that records every call and forwards it to a target. It
      # inherits from BasicObject so almost nothing is defined on it, which
      # means almost every call goes through method_missing.
      class Recorder < BasicObject
        attr_reader :calls

        def initialize(target)
          @target = target
          @calls = []
        end

        def method_missing(name, *args, &block)
          @calls << name
          @target.__send__(name, *args, &block)
        end

        def respond_to_missing?(name, include_private = false)
          @target.respond_to?(name, include_private)
        end
      end

      # A hash-backed config: `config.port` reads the :port key.
      class Config
        def initialize(values)
          @values = values
        end

        def method_missing(name, *args)
          key = name.to_s.chomp("=").to_sym
          return super unless @values.key?(key)

          name.end_with?("=") ? @values[key] = args.first : @values[key]
        end

        def respond_to_missing?(name, include_private = false)
          @values.key?(name.to_s.chomp("=").to_sym) || super
        end
      end

      def self.run
        Utils.header("method_missing")

        sloppy = Sloppy.new
        Utils.assert_equal("HELLO", sloppy.shout_hello)
        puts "sloppy.shout_hello => #{sloppy.shout_hello.inspect}"

        # Calling `super` for names we don't handle keeps the normal error.
        # Forgetting it would silently swallow typos (they would return nil).
        Utils.assert_raises(NoMethodError) { sloppy.whisper }

        Utils.header("Always pair it with respond_to_missing?")

        # Without respond_to_missing?, the object works but lies about it:
        Utils.assert_equal(false, sloppy.respond_to?(:shout_hello))
        # sloppy.method(:shout_hello) # NameError: undefined method 'shout_hello'
        Utils.assert_raises(NameError) { sloppy.method(:shout_hello) }

        # With it, respond_to? tells the truth and `method` returns a real
        # Method object you can pass around like any other.
        polite = Polite.new
        Utils.assert(polite.respond_to?(:shout_ruby))
        Utils.assert_equal(false, polite.respond_to?(:whisper))
        shout = polite.method(:shout_ruby)
        Utils.assert_equal("RUBY", shout.call)
        puts "polite.method(:shout_ruby).call => #{shout.call.inspect}"

        Utils.header("A recording proxy")

        list = [3, 1, 2]
        proxy = Recorder.new(list)
        Utils.assert_equal([1, 2, 3], proxy.sort)
        proxy << 4
        Utils.assert_equal(4, proxy.size)
        Utils.assert_equal(%i[sort << size], proxy.calls)
        # The call really reached the target.
        Utils.assert_equal([3, 1, 2, 4], list)
        puts "Recorded calls: #{proxy.calls.inspect}"

        Utils.header("A hash-backed config object")

        config = Config.new(host: "localhost", port: 8080)
        Utils.assert_equal(8080, config.port)
        config.port = 3000
        Utils.assert_equal(3000, config.port)
        Utils.assert(config.respond_to?(:host))
        Utils.assert_raises(NoMethodError) { config.timeout }
        puts "config.host = #{config.host}, config.port = #{config.port}"

        Utils.header("Costs, and better tools")

        # method_missing is slower (Ruby searches the whole chain first and
        # can't cache the lookup), hides methods from docs and editors, and
        # is easy to get subtly wrong. When the names are known up front,
        # generate real methods with define_method (class 30) instead.
        #
        # For delegation the stdlib already has proxies built on these ideas:
        # SimpleDelegator forwards everything to a wrapped object...
        wrapped = SimpleDelegator.new([1, 2, 3])
        Utils.assert_equal(6, wrapped.sum)
        Utils.assert_equal([1, 2, 3], wrapped.__getobj__)

        # ...and Forwardable defines explicit forwarding methods, which is
        # faster and documents exactly what is exposed.
        playlist_class = Class.new do
          extend Forwardable
          def_delegators :@songs, :size, :first

          def initialize(songs) = @songs = songs
        end
        playlist = playlist_class.new(%w[intro outro])
        Utils.assert_equal(2, playlist.size)
        Utils.assert_equal("intro", playlist.first)
        Utils.assert_equal(false, playlist.respond_to?(:last))
        puts "Forwardable playlist: size #{playlist.size}, first #{playlist.first.inspect}"
      end
    end
  end
end
