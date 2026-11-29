# frozen_string_literal: true

module Classes
  module Metaprogramming
    # Class 29: send and introspection.
    #
    # Calling a method in Ruby is "sending a message" to an object, and the
    # message name can be any Symbol computed at runtime. Objects can also be
    # asked what they are, what they can do and what state they hold. Rust has
    # nothing like this (no runtime reflection); in JS it is `obj[name]()` and
    # `Object.keys(obj)`, but Ruby goes much further.
    module SendAndIntrospection
      class Account
        attr_reader :owner

        def initialize(owner, balance)
          @owner = owner
          @balance = balance
        end

        def deposit(amount)
          @balance += amount
        end

        private

        def secret_pin
          1234
        end
      end

      class SavingsAccount < Account
        def rate
          0.05
        end
      end

      def self.run
        account = Account.new("ana", 100)

        Utils.header("send vs public_send")

        # `obj.send(:name, *args)` is the same call as `obj.name(*args)`, but
        # the name is data: it can come from a variable, a config, user input.
        method_name = :deposit
        Utils.assert_equal(150, account.send(method_name, 50))
        puts "account.send(:deposit, 50) => balance 150"

        # `send` ignores visibility: it can call private methods. Handy in
        # tests, dangerous with user input. `public_send` respects visibility,
        # so it is the one to use for dynamic dispatch.
        Utils.assert_equal(1234, account.send(:secret_pin))
        # account.secret_pin # NoMethodError: private method 'secret_pin' called
        Utils.assert_raises(NoMethodError) { account.public_send(:secret_pin) }
        Utils.assert_equal(175, account.public_send(:deposit, 25))

        Utils.header("respond_to?")

        # Duck typing check: "can I send this message?". Private methods are
        # hidden unless you pass `true` as the second argument.
        Utils.assert(account.respond_to?(:deposit))
        Utils.assert_equal(false, account.respond_to?(:secret_pin))
        Utils.assert(account.respond_to?(:secret_pin, true))
        Utils.assert_equal(false, account.respond_to?(:withdraw))

        Utils.header("Listing methods")

        # `methods` lists everything an object answers to, including what it
        # inherits from Object and Kernel (dozens of names).
        Utils.assert(account.methods.include?(:deposit))
        Utils.assert(account.methods.include?(:object_id))
        Utils.assert_equal(false, account.methods.include?(:secret_pin))

        # Passing `false` keeps only what the class itself defines. On a
        # class, `instance_methods(false)` lists the public instance methods it
        # declares, without the inherited ones.
        Utils.assert_equal(%i[deposit owner], Account.instance_methods(false).sort)
        Utils.assert_equal([:rate], SavingsAccount.instance_methods(false))
        # Surprise: `initialize` is always private, that's why you can't call
        # `account.initialize` yourself, only `Account.new` can.
        Utils.assert_equal(%i[initialize secret_pin], Account.private_instance_methods(false).sort)
        puts "Account.instance_methods(false) => #{Account.instance_methods(false).sort.inspect}"

        # `public_methods(false)` on an object: its class's public methods
        # (plus any singleton ones), still without Object's.
        Utils.assert(account.public_methods(false).include?(:deposit))
        Utils.assert_equal(false, account.public_methods(false).include?(:object_id))

        # `method_defined?` asks a class about public/protected instance methods
        # (inherited ones count); private ones need private_method_defined?.
        Utils.assert(SavingsAccount.method_defined?(:deposit))
        Utils.assert_equal(false, SavingsAccount.method_defined?(:deposit, false))
        Utils.assert_equal(false, Account.method_defined?(:secret_pin))
        Utils.assert(Account.private_method_defined?(:secret_pin))

        Utils.header("Instance variables")

        # Instance variables are not declared on the class: each object has
        # its own set, created on first assignment.
        Utils.assert_equal(%i[@owner @balance], account.instance_variables)
        Utils.assert_equal(175, account.instance_variable_get(:@balance))

        # instance_variable_set pierces encapsulation (no setter needed) and
        # can even create brand new ivars. Useful for tooling, rarely for apps.
        account.instance_variable_set(:@balance, 0)
        account.instance_variable_set(:@frozen_until, "2027")
        Utils.assert_equal(10, account.deposit(10))
        Utils.assert(account.instance_variable_defined?(:@frozen_until))
        puts "ivars after set: #{account.instance_variables.inspect}"

        Utils.header("class, superclass, ancestors")

        savings = SavingsAccount.new("bob", 0)
        Utils.assert_equal(SavingsAccount, savings.class)
        Utils.assert_equal(Account, SavingsAccount.superclass)
        Utils.assert_equal(Object, Account.superclass)
        # `ancestors` is the method lookup order: classes AND included modules.
        # (Only the first three are asserted exactly: libraries such as `pp`
        # can mix extra modules into Object.)
        Utils.assert_equal([SavingsAccount, Account, Object], SavingsAccount.ancestors.first(3))
        Utils.assert(SavingsAccount.ancestors.include?(Kernel))
        Utils.assert_equal(BasicObject, SavingsAccount.ancestors.last)
        Utils.assert(savings.is_a?(Account))
        Utils.assert_equal(false, savings.instance_of?(Account))
        short_names = SavingsAccount.ancestors.first(3).map { |mod| mod.name.split("::").last }
        puts "SavingsAccount.ancestors starts with #{short_names.join(' -> ')}"

        Utils.header("Dynamic dispatch tables")

        # A Hash from user-facing commands to method names replaces a big
        # `case`. `then` (alias `yield_self`) pipes a value into a block, so
        # the lookup and the call read left to right, like a Rust `.map()`.
        operations = { "add" => :+, "sub" => :-, "mul" => :* }.freeze
        calculate = ->(op, a, b) { operations.fetch(op).then { |name| a.public_send(name, b) } }
        Utils.assert_equal(5, calculate.call("add", 2, 3))
        Utils.assert_equal(6, calculate.call("mul", 2, 3))
        Utils.assert_raises(KeyError) { calculate.call("pow", 2, 3) }
        puts "calculate('sub', 10, 4) => #{calculate.call('sub', 10, 4)}"

        # `then` is useful on its own too: transform a value without a temp.
        Utils.assert_equal("ANA!", account.owner.then { |name| "#{name.upcase}!" })
      end
    end
  end
end
