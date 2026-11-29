# frozen_string_literal: true

module Classes
  module Metaprogramming
    # Class 32: the eval family.
    #
    # A block normally runs with the `self` of the place where it was written.
    # instance_eval / class_eval / instance_exec run a block with a DIFFERENT
    # `self`, chosen by the caller. That single trick powers Ruby DSLs like
    # RSpec's `describe`, Rails routes or Gemfiles. (JS gets close with
    # `fn.call(thisArg)`; Rust has no way to rebind `self` in a closure.)
    module EvalFamily
      class Wallet
        def initialize(cents)
          @cents = cents
        end
      end

      # A tiny HTML builder. Each tag method takes a block and evaluates it
      # with the builder as `self`, so nested blocks can call `tag`, `text`...
      # without a receiver.
      class Html
        def self.build(&) = new.tap { |html| html.instance_eval(&) }.to_s

        def initialize
          @parts = []
        end

        def tag(name, content = nil, &block)
          @parts << "<#{name}>"
          content ? text(content) : instance_eval(&block)
          @parts << "</#{name}>"
        end

        def text(value)
          @parts << value.to_s
        end

        def to_s = @parts.join
      end

      def self.page_title = "Ruby"

      def self.run
        Utils.header("instance_eval: self becomes the receiver")

        wallet = Wallet.new(250)
        # Wallet has no reader for @cents, but inside instance_eval `self` IS
        # the wallet, so its instance variables and private methods are
        # visible. Powerful, and a deliberate break of encapsulation.
        Utils.assert_equal(250, wallet.instance_eval { @cents })
        Utils.assert_equal(wallet, wallet.instance_eval { self })
        puts "wallet.instance_eval { @cents } => #{wallet.instance_eval { @cents }}"

        # Locals from the surrounding code are still visible: it's a closure.
        bonus = 50
        Utils.assert_equal(300, wallet.instance_eval { @cents + bonus })

        Utils.header("class_eval: reopen a class without `class`")

        # class_eval (alias module_eval) runs the block with self = the class,
        # so `def` inside it defines instance methods, as in a class body.
        # Unlike the `class` keyword, it works inside methods and with a class
        # held in a variable. (A fresh class per run keeps re-runs warning-free.)
        account = Class.new(Wallet)
        account.class_eval do
          def cents = @cents

          attr_writer :label
        end
        Utils.assert_equal(99, account.new(99).cents)
        Utils.assert(account.method_defined?(:label=))

        # Compare: instance_eval on a class defines CLASS methods, because a
        # `def` there lands on the class object itself (its singleton class).
        account.instance_eval do
          def zero = new(0)
        end
        Utils.assert_equal(0, account.zero.cents)
        Utils.assert_equal(false, account.method_defined?(:zero))
        Utils.assert_equal(Module.instance_method(:class_eval), Module.instance_method(:module_eval))
        puts "class_eval added #cents, instance_eval added .zero"

        Utils.header("instance_exec: same, but with arguments")

        # instance_eval passes the receiver as the only block argument;
        # instance_exec lets you pass your own.
        add = ->(extra) { @cents + extra }
        Utils.assert_equal(260, wallet.instance_exec(10, &add))

        # instance_eval only takes arguments in its STRING form
        # (`instance_eval(code, file, line)`); with a block it accepts none, so
        # passing 10 raises "wrong number of arguments (given 1, expected 0)".
        Utils.assert_raises(ArgumentError) { wallet.instance_eval(10, &add) }
        # Without the 10, the lambda receives the wallet itself as `extra`,
        # and `@cents + wallet` fails: that's why instance_exec exists.
        Utils.assert_raises(TypeError) { wallet.instance_eval(&add) }
        puts "wallet.instance_exec(10) { |extra| @cents + extra } => #{wallet.instance_exec(10, &add)}"

        Utils.header("A small DSL")

        title = page_title
        page = Html.build do
          tag(:div) do
            tag(:h1, title)
            tag(:ul) do
              %w[blocks procs lambdas].each { |item| tag(:li, item) }
            end
          end
        end
        expected = "<div><h1>Ruby</h1><ul><li>blocks</li><li>procs</li><li>lambdas</li></ul></div>"
        Utils.assert_equal(expected, page)
        puts page

        # The catch of instance_eval DSLs: inside the block, `self` is the
        # builder, so methods of the caller are NOT reachable. `page_title`
        # exists on EvalFamily (self here), but the block looks for it on Html.
        # That's why `title` above was copied into a local first.
        Utils.assert_equal("Ruby", page_title)
        Utils.assert_raises(NameError) { Html.build { tag(:h1, page_title) } }

        Utils.header("String eval: avoid it")

        # `eval("code")` compiles a string at runtime. With any outside input
        # it is code injection, it's slow, and tools can't read it. Every
        # example above passed a BLOCK, which is checked by the parser like
        # normal code. Strings are only for rare cases, like debugging tools
        # reading variables from a `binding` (a snapshot of a scope):
        secret = 42
        puts "secret is #{secret}, binding.eval(\"secret + 1\") => #{binding.eval('secret + 1')}"
        Utils.assert_equal(42, binding.local_variable_get(:secret))
        Utils.assert_equal(43, binding.eval("secret + 1"))
      end
    end
  end
end
