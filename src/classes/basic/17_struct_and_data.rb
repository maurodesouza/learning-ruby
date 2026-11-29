# frozen_string_literal: true

module Classes
  module Basic
    # Class 17: Struct and Data.
    #
    # Writing a class just to hold a few named fields is tedious (initialize,
    # readers, ==, to_s...). Struct and Data generate all of that for you,
    # like Rust's `#[derive(Debug, PartialEq, Clone)] struct`. Struct is
    # mutable; Data (Ruby 3.2+) is immutable, the closer match to a Rust
    # struct without `mut`.
    module StructAndData
      # Struct.new returns a new class. Assigning it to a constant names it.
      Point = Struct.new(:x, :y) do
        # The block is the class body: add methods as usual.
        def distance_to_origin = Math.sqrt((x**2) + (y**2))

        def to_s = "(#{x}, #{y})"
      end

      # keyword_init: true makes keywords mandatory (no positional args).
      Options = Struct.new(:verbose, :color, keyword_init: true)

      # Data.define works the same way, but the result is immutable.
      Coordinates = Data.define(:lat, :lng) do
        def to_s = "#{lat},#{lng}"
      end

      def self.run
        Utils.header("Struct basics")

        # Positional or keyword arguments both work (Ruby 3.2+).
        point = Point.new(3, 4)
        Utils.assert_equal(point, Point.new(x: 3, y: 4))
        Utils.assert_equal(3, point.x)
        Utils.assert_equal(5.0, point.distance_to_origin)
        Utils.assert_equal("(3, 4)", point.to_s)
        puts "point = #{point}, inspect = #{Point.new(1, 2).inspect}"

        # Missing positional members default to nil, extra ones raise.
        Utils.assert_equal(nil, Point.new(1).y)
        Utils.assert_raises(ArgumentError) { Point.new(1, 2, 3) }

        # A keyword_init Struct rejects positional arguments.
        Utils.assert_equal(true, Options.new(verbose: true).verbose)
        Utils.assert_raises(ArgumentError) { Options.new(true, false) }

        Utils.header("Struct is mutable and compared by value")

        # Setters are generated for every member.
        point.x = 10
        Utils.assert_equal(10, point.x)
        point[:y] = 20 # struct members can also be indexed by name...
        Utils.assert_equal(20, point[1]) # ...or by position
        Utils.assert_equal(false, point.frozen?)

        # == compares members, not identity (unlike a plain class).
        Utils.assert_equal(Point.new(1, 2), Point.new(1, 2))
        Utils.assert(Point.new(1, 2) != Point.new(2, 1))
        # eql? and hash are generated too, so structs work as Hash keys.
        Utils.assert_equal(:found, { Point.new(0, 0) => :found }[Point.new(0, 0)])

        # Conversions and introspection.
        Utils.assert_equal([10, 20], point.to_a)
        Utils.assert_equal({ x: 10, y: 20 }, point.to_h)
        Utils.assert_equal(%i[x y], Point.members)
        x, y = *point # to_a means a struct can be splatted
        Utils.assert_equal([10, 20], [x, y])

        Utils.header("Data is immutable")

        home = Coordinates.new(lat: 38.7, lng: -9.1)
        Utils.assert_equal(home, Coordinates.new(38.7, -9.1)) # positional works too
        Utils.assert_equal("38.7,-9.1", home.to_s)
        Utils.assert(home.frozen?)
        puts "home = #{home.inspect}"

        # There are no setters at all...
        # home.lat = 0 # NoMethodError: undefined method 'lat='
        Utils.assert_raises(NoMethodError) { home.lat = 0 }
        Utils.assert_equal(false, home.respond_to?(:lat=))
        # ...and the object is frozen, so even sneaking in fails.
        Utils.assert_raises(FrozenError) { home.instance_variable_set(:@lat, 0) }

        # Unlike Struct, every member is required (and no extras allowed).
        Utils.assert_raises(ArgumentError) { Coordinates.new(38.7) }
        Utils.assert_raises(ArgumentError) { Coordinates.new(lat: 1) }
        Utils.assert_raises(ArgumentError) { Coordinates.new(1, 2, 3) }

        # To "change" a Data value, make a modified copy with `with`, like
        # Rust's `Point { x: 1, ..old }`. The original stays untouched.
        moved = home.with(lng: 0.0)
        Utils.assert_equal(Coordinates.new(38.7, 0.0), moved)
        Utils.assert_equal(-9.1, home.lng)
        Utils.assert_equal({ lat: 38.7, lng: 0.0 }, moved.to_h)
        Utils.assert_equal(%i[lat lng], Coordinates.members)
        puts "moved = #{moved}, home is still #{home}"

        Utils.header("Pattern matching")

        # Both define deconstruct and deconstruct_keys (see class 11).
        case Point.new(0, 5)
        in [0, y_axis]
          Utils.assert_equal(5, y_axis)
        end
        home => Coordinates(lat:, lng: Float => lng)
        Utils.assert_equal([38.7, -9.1], [lat, lng])
        Utils.assert_equal(false, (moved in { lng: ..-1 }))

        Utils.header("Which one should I use?")

        # - Data: small immutable values (money, coordinates, results, events).
        #   This should be your default for "a bag of named fields".
        # - Struct: when you really need mutation, or positional optional
        #   fields, or quick throwaway records.
        # - A class: when the object has real behaviour, invariants to
        #   protect, or private state.
        # They are all ordinary classes under the hood:
        Utils.assert(Point < Struct)
        Utils.assert(Coordinates < Data)
        Utils.assert_equal(Class, Coordinates.class)
      end
    end
  end
end
