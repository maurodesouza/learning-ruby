# frozen_string_literal: true

module Classes
  module Basic
    # Class 14: classes.
    #
    # A Ruby class bundles state (instance variables) and behaviour
    # (methods). Unlike a Rust struct, its fields are always private: the
    # outside world only ever talks to an object by calling methods on it.
    module DefiningClasses
      class Account
        # A class-level instance variable: it belongs to the Account class
        # object itself, so it works as a counter shared by the class.
        @created = 0

        # In the class body, self is the class itself.
        SELF_IN_BODY = self

        class << self
          attr_reader :created
        end

        # `def self.name` defines a class method (like a Rust associated
        # function such as `Account::open`).
        def self.open(owner)
          new(owner, 0)
        end

        def self.track_creation
          @created += 1
        end

        # attr_reader generates `def owner = @owner`; attr_writer generates
        # `def nickname=(value)`; attr_accessor generates both.
        attr_reader :owner
        attr_accessor :nickname

        # `new` allocates the object and then calls `initialize`.
        def initialize(owner, balance)
          @owner = owner     # instance variables live in each object
          @balance = balance
          @nickname = nil
          self.class.track_creation
        end

        def deposit(amount)
          # Private methods may be called with the literal receiver `self.`
          # (Ruby 2.7+). For a setter it is required: `balance = ...` alone
          # would create a local variable instead of calling `balance=`.
          self.balance = balance + amount
          self # returning self allows chaining
        end

        # protected: callable on any Account from inside Account methods,
        # so two accounts can compare without exposing balance publicly.
        def richer_than?(other) = balance > other.balance

        def to_s = "#{owner}'s account"

        def inspect = "#<Account owner=#{owner.inspect}>"

        protected

        attr_reader :balance

        private

        attr_writer :balance

        def secret_pin = 1234
      end

      # Value-like objects override == (and eql?/hash to work as Hash keys).
      class Color
        attr_reader :name

        def initialize(name)
          @name = name
        end

        def ==(other) = other.is_a?(Color) && name == other.name

        alias eql? ==

        def hash = [Color, name].hash
      end

      def self.run
        Utils.header("Defining and creating objects")

        ana = Account.new("Ana", 100)
        Utils.assert_equal("Ana", ana.owner)
        Utils.assert_equal(Account, ana.class)

        # attr_accessor gives both a getter and a setter.
        ana.nickname = "savings"
        Utils.assert_equal("savings", ana.nickname)

        # There is no direct field access from outside.
        Utils.assert_raises(NoMethodError) { ana.owner = "Eve" } # only a reader
        Utils.assert_equal(100, ana.instance_variable_get(:@balance)) # reflection only

        Utils.header("to_s and inspect")

        # to_s is used by string interpolation and puts; inspect by p and in
        # error messages. Override both for readable output.
        Utils.assert_equal("Ana's account", "#{ana}")
        Utils.assert_equal('#<Account owner="Ana">', ana.inspect)
        puts "to_s: #{ana} | inspect: #{ana.inspect}"

        Utils.header("Class methods and class-level state")

        before = Account.created
        bob = Account.open("Bob")
        Utils.assert_equal(before + 1, Account.created)
        puts "accounts created so far: #{Account.created}"

        Utils.header("Visibility")

        # public (default): callable from anywhere.
        bob.deposit(50).deposit(25)
        Utils.assert(ana.richer_than?(bob))

        # protected: works inside the class on another instance (above),
        # but not from outside.
        Utils.assert_raises(NoMethodError) { bob.balance }

        # private: can only be called without an explicit receiver, i.e.
        # from inside the object itself. NoMethodError otherwise.
        # ana.secret_pin # NoMethodError: private method 'secret_pin' called
        Utils.assert_raises(NoMethodError) { ana.secret_pin }
        Utils.assert_raises(NoMethodError) { ana.balance = 0 }

        # `send` ignores visibility (a metaprogramming escape hatch, more in a
        # later class); `public_send` respects it, so prefer it.
        Utils.assert_equal(1234, ana.send(:secret_pin))
        Utils.assert_raises(NoMethodError) { ana.public_send(:secret_pin) }
        Utils.assert_equal("Ana", ana.public_send(:owner))

        Utils.header("self")

        # Inside an instance method, self is the object; inside the class
        # body or a `def self.` method, self is the class.
        Utils.assert(bob.deposit(0).equal?(bob))
        Utils.assert(Account::SELF_IN_BODY.equal?(Account))
        Utils.assert(Account.open("Cy").instance_of?(Account)) # `new` inside open = Account.new

        Utils.header("Equality")

        # By default == means "same object" (like comparing references).
        Utils.assert(Account.new("X", 1) != Account.new("X", 1))

        # Color overrides ==, so equal names mean equal colors.
        Utils.assert_equal(Color.new("red"), Color.new("red"))
        Utils.assert(Color.new("red") != Color.new("blue"))
        Utils.assert_equal(false, Color.new("red").equal?(Color.new("red")))

        # Hash keys use eql? and hash, so both must agree with ==.
        stock = { Color.new("red") => 3 }
        Utils.assert_equal(3, stock[Color.new("red")])
        Utils.assert_equal(1, [Color.new("red"), Color.new("red")].uniq.size)
        puts "Color.new(\"red\") works as a Hash key: #{stock[Color.new("red")]}"

        # For <, >, between? and friends, include Comparable (class 25).
      end
    end
  end
end
