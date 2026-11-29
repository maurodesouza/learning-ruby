# frozen_string_literal: true

module Classes
  module Basic
    # Class 4: strings and symbols.
    #
    # Ruby has a single String type (no &str vs String split like Rust) and it
    # can be mutable. Symbols (`:name`) are a second, lightweight kind of
    # "name": immutable, unique identifiers used as hash keys and labels.
    module StringsAndSymbols
      def self.run
        Utils.header("Quotes and interpolation")

        # Double quotes interpolate `#{}` and understand escapes like "\n".
        # Single quotes are literal: what you type is what you get.
        name = "Ruby"
        Utils.assert_equal("Hello, Ruby!", "Hello, #{name}!")
        Utils.assert_equal('Hello, #{name}!', 'Hello, #{name}!')
        Utils.assert_equal(1, "\n".size)
        Utils.assert_equal(2, '\n'.size) # a backslash and an "n"
        # Any expression works inside #{}, and to_s is called on the result.
        Utils.assert_equal("2 + 2 = 4", "2 + 2 = #{2 + 2}")

        Utils.header("Heredocs")

        # `<<~` strips the common indentation, so the text can follow the code.
        poem = <<~TEXT
          Roses are red,
            #{name} is too.
        TEXT
        Utils.assert_equal("Roses are red,\n  Ruby is too.\n", poem)
        puts poem

        Utils.header("Frozen literals and mutable copies")

        # The first line of this file is `# frozen_string_literal: true`, so
        # every literal here is frozen (like a Rust `&'static str`).
        literal = "abc"
        Utils.assert(literal.frozen?)
        # literal << "d" # FrozenError: can't modify frozen String
        Utils.assert_raises(FrozenError) { literal << "d" }

        # Methods without `!` return a NEW string, so they work on frozen ones.
        Utils.assert_equal("ABC", literal.upcase)

        # To get a mutable String (like Rust's `String::from`), use any of:
        buffer = +"" # unary plus: an unfrozen copy (or self if not frozen)
        buffer << "a" << "b"
        copy = literal.dup
        copy << "d"
        built = String.new("x")
        built << "y"
        Utils.assert_equal(%w[ab abcd xy], [buffer, copy, built])
        Utils.assert_equal("abc", literal) # the original is untouched

        # Same literal, same frozen object: Ruby deduplicates them.
        Utils.assert("abc".equal?(literal))

        Utils.header("Common methods")

        text = "  Hello, World  "
        Utils.assert_equal("Hello, World", text.strip)
        Utils.assert_equal("  HELLO, WORLD  ", text.upcase)
        Utils.assert_equal(%w[a b c], "a,b,c".split(","))
        Utils.assert_equal(%w[a b], "a  b".split) # by whitespace

        # `sub` replaces the first match, `gsub` all of them (strings or regex).
        Utils.assert_equal("b-a-a", "a-a-a".sub("a", "b"))
        Utils.assert_equal("b-b-b", "a-a-a".gsub("a", "b"))
        Utils.assert_equal("a2b4", "a1b2".gsub(/\d/) { |digit| (digit.to_i * 2).to_s })

        Utils.assert("ruby".include?("ub"))
        Utils.assert("ruby".start_with?("ru"))
        Utils.assert("ruby".end_with?("by"))
        Utils.assert_equal(%w[r u b y], "ruby".chars)
        Utils.assert_equal("**hi**", "hi".center(6, "*"))
        Utils.assert_equal("abab", "ab" * 2)
        Utils.assert_equal("ybur", "ruby".reverse)

        # Slicing: index, negative index, start + length, and ranges.
        word = "language"
        Utils.assert_equal("l", word[0])
        Utils.assert_equal("e", word[-1])
        Utils.assert_equal("lan", word[0, 3])
        Utils.assert_equal("guage", word[3..])
        Utils.assert_equal(nil, word[100]) # out of range: nil, not a panic

        # `format` (alias `sprintf`) and `%` work like printf / Rust's format!.
        Utils.assert_equal("pi = 3.14", format("pi = %.2f", Math::PI))
        Utils.assert_equal("007", "%03d" % 7)
        Utils.assert_equal("a=1 b=2", "a=%d b=%d" % [1, 2])
        puts format("%-6s|%6s|", "left", "right")

        Utils.header("Symbols")

        # A symbol is an interned, frozen name. Every `:status` in the whole
        # program is the very same object; every "status" literal written in a
        # file without the magic comment would be a new String.
        Utils.assert_equal(:status.object_id, :status.object_id)
        Utils.assert(:status.frozen?)
        Utils.assert_equal(Symbol, :status.class)

        # Converting back and forth.
        Utils.assert_equal(:status, "status".to_sym)
        Utils.assert_equal("status", :status.to_s)
        Utils.assert_equal(:"with space", "with space".to_sym)

        # Symbols are identifiers: method names, hash keys, options.
        Utils.assert("hi".respond_to?(:upcase))
        options = { color: :red }
        Utils.assert_equal(:red, options[:color])
        # A string key is a DIFFERENT key:
        Utils.assert_equal(nil, options["color"])
        # :status << "x" # NoMethodError: symbols have no mutating methods
        Utils.assert_raises(NoMethodError) { :status.send(:<<, "x") }

        Utils.header("Comparing strings and symbols")

        # `==` compares contents, `equal?` compares identity (same object).
        a = String.new("hi")
        b = String.new("hi")
        Utils.assert(a == b)
        Utils.assert(!a.equal?(b)) # two different objects with equal content
        Utils.assert(:hi.equal?(:hi)) # symbols: always the same object

        # A string is never equal to a symbol, even with the same text.
        Utils.assert(:hi != "hi")
        Utils.assert_equal(:hi.to_s, "hi")
        Utils.assert_equal(0, "a" <=> "a")
        Utils.assert_equal(-1, "a" <=> "b")
        Utils.assert("hello".casecmp?("HELLO"))
      end
    end
  end
end
