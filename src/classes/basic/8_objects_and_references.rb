# frozen_string_literal: true

module Classes
  module Basic
    # Class 8: objects and references.
    #
    # Rust makes you choose between Copy, Move and Clone, and the borrow
    # checker tracks who owns what. Ruby has none of that: every variable is a
    # reference to an object on the heap (like objects in JS or Rc<RefCell<T>>
    # in Rust). Assigning or passing a value never copies it and never moves
    # it: it just adds one more name pointing to the same object.
    module ObjectsAndReferences
      def self.run
        Utils.header("Assignment shares the object")

        # In Rust, `let b = a;` with a String MOVES it and `a` becomes unusable.
        # In Ruby both names stay valid and point to the SAME object.
        a = +"hello"
        b = a
        Utils.assert(a.equal?(b))
        Utils.assert_equal(a.object_id, b.object_id)

        # So a mutation through one name is visible through the other.
        b << " world"
        Utils.assert_equal("hello world", a)

        # Reassigning a name only re-points that name; the object is untouched.
        b = +"something else"
        Utils.assert_equal("hello world", a)
        Utils.assert(!a.equal?(b))
        puts "a = #{a.inspect}, b = #{b.inspect}"

        Utils.header("Passing to a method passes the reference")

        # Mutating the parameter changes the caller's object...
        list = [1, 2]
        append_three(list)
        Utils.assert_equal([1, 2, 3], list)

        # ...but reassigning the parameter only changes the method's local name.
        # (Ruby is "pass by object reference", not C++'s pass by reference.)
        replace_with_empty(list)
        Utils.assert_equal([1, 2, 3], list)

        Utils.header("Immediate values")

        # Small integers, nil, true, false and symbols are immutable and
        # unique: there is only one `1` and one `:ok`, so sharing them is like
        # Rust's Copy, nothing can change them behind your back.
        Utils.assert(1.equal?(1))
        Utils.assert(nil.equal?(nil))
        Utils.assert(:ok.equal?(:ok))
        Utils.assert(1.frozen? && nil.frozen? && :ok.frozen?)

        # `x += 1` builds a NEW integer and re-points x; y keeps the old one.
        x = 1
        y = x
        x += 1
        Utils.assert_equal([2, 1], [x, y])

        Utils.header("==, eql? and equal?")

        # `==`     same value (with numeric conversion), like PartialEq.
        # `eql?`   same value AND same type, used for Hash keys.
        # `equal?` same object (identity), like comparing pointers.
        Utils.assert(1 == 1.0)
        Utils.assert(!1.eql?(1.0))
        Utils.assert(1.eql?(1))
        first = [1, 2]
        second = [1, 2]
        Utils.assert(first == second)
        Utils.assert(first.eql?(second))
        Utils.assert(!first.equal?(second))

        # That's why 1 and 1.0 are different hash keys.
        Utils.assert_equal(2, { 1 => :int, 1.0 => :float }.size)

        Utils.header("dup vs clone")

        # Both make a shallow copy (like Rust's .clone() on the outer value).
        # The difference: `clone` keeps the frozen state and singleton methods,
        # `dup` gives you a plain, unfrozen copy.
        original = Object.new
        def original.greet = "hi" # a singleton method, only on this object
        original.freeze

        cloned = original.clone
        duped = original.dup
        Utils.assert(cloned.frozen?)
        Utils.assert_equal("hi", cloned.greet)
        Utils.assert(!duped.frozen?)
        # duped.greet # NoMethodError: dup drops singleton methods
        Utils.assert_raises(NoMethodError) { duped.greet }
        Utils.assert(!original.clone(freeze: false).frozen?)

        Utils.header("Shallow vs deep copy")

        # A copy duplicates the outer array, but the inner arrays are shared.
        grid = [[1, 2], [3, 4]]
        shallow = grid.dup
        shallow[0] << 99
        Utils.assert_equal([1, 2, 99], grid[0]) # the original changed too!
        shallow << [5]
        Utils.assert_equal(2, grid.size) # but the outer array is separate

        # A deep copy: serialize and deserialize the whole object graph.
        # (Works for plain data; not for procs, IO or singleton objects.)
        deep = Marshal.load(Marshal.dump(grid))
        deep[0] << 100
        Utils.assert_equal([1, 2, 99], grid[0])
        Utils.assert_equal([1, 2, 99, 100], deep[0])
        puts "grid = #{grid.inspect}, deep = #{deep.inspect}"

        Utils.header("freeze")

        # Freezing is Ruby's closest thing to Rust's immutable-by-default: any
        # mutation afterwards raises FrozenError.
        config = { env: "prod" }
        config.freeze
        Utils.assert(config.frozen?)
        # config[:env] = "dev" # FrozenError: can't modify frozen Hash
        Utils.assert_raises(FrozenError) { config[:env] = "dev" }

        # freeze is shallow as well: the values inside are not frozen.
        tags = [+"a", +"b"].freeze
        tags[0] << "!"
        Utils.assert_equal("a!", tags[0])
        Utils.assert_raises(FrozenError) { tags << "c" }

        # There is no unfreeze: make a copy with dup instead.
        editable = config.dup
        editable[:env] = "dev"
        Utils.assert_equal(["prod", "dev"], [config[:env], editable[:env]])
      end

      def self.append_three(array)
        array << 3
      end

      def self.replace_with_empty(array)
        array = [] # only rebinds the local name `array`
        array
      end
    end
  end
end
