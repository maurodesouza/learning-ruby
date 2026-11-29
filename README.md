# learning-ruby

## Overview

This project is my hands-on guide to **reading and writing Ruby**. It's split
into small lessons ("classes"), each one focused on a single topic. Lessons live
under `src/classes/` and run one at a time from `src/main.rb`, so you can open a
lesson, tweak the code, run it and see what happens.

Most lessons use `Utils.assert_equal` / `Utils.assert` (from
[`src/utils/assert.rb`](src/utils/assert.rb), the Ruby version of Rust's
`assert_eq!` / `assert!`) instead of prints, so if the program runs without
raising, every assumption in the file is true.

This README is a **quick recap** of the lessons. Read it when you forget how
something works, then jump into the lesson file for the full example.

> I came from the Rust version of this repo, so a lot of notes here compare
> Ruby with Rust.

## Contents

**Basics**

1. [Variables and Constants](#1-variables-and-constants)
2. [Scopes](#2-scopes)
3. [Scalar Types](#3-scalar-types)
4. [Strings and Symbols](#4-strings-and-symbols)
5. [Arrays](#5-arrays)
6. [Hashes](#6-hashes)
7. [Ranges](#7-ranges)
8. [Objects and References](#8-objects-and-references)
9. [Methods](#9-methods)
10. [Flow Control](#10-flow-control)
11. [Pattern Matching](#11-pattern-matching)
12. [Iterators](#12-iterators)
13. [Exceptions](#13-exceptions)
14. [Classes](#14-classes)
15. [Inheritance](#15-inheritance)
16. [Modules as Namespaces](#16-modules-as-namespaces)
17. [Struct and Data](#17-struct-and-data)

**Blocks**

18. [Blocks and Yield](#18-blocks-and-yield)
19. [Procs](#19-procs)
20. [Lambdas](#20-lambdas)
21. [Closures](#21-closures)
22. [Method Objects](#22-method-objects)
23. [Enumerators](#23-enumerators)

**Mixins**

24. [Include and Extend](#24-include-and-extend)
25. [Comparable and Enumerable](#25-comparable-and-enumerable)
26. [Prepend](#26-prepend)
27. [Refinements](#27-refinements)

**Metaprogramming**

28. [Open Classes](#28-open-classes)
29. [Send and Introspection](#29-send-and-introspection)
30. [Define Method](#30-define-method)
31. [Method Missing](#31-method-missing)
32. [Eval Family](#32-eval-family)
33. [Singleton Class and Hooks](#33-singleton-class-and-hooks)

**Concurrency**

34. [Threads](#34-threads)
35. [Mutex](#35-mutex)
36. [Queue](#36-queue)
37. [Condition Variable](#37-condition-variable)
38. [Fibers](#38-fibers)
39. [Ractors](#39-ractors)

**Extras**

- [Exercises](#exercises)
- [Which one do I use?](#which-one-do-i-use)
- [How to run](#how-to-run)

---

# Basics

## 1. Variables and Constants

> Lesson file: [`src/classes/basic/1_variables_and_constants.rb`](src/classes/basic/1_variables_and_constants.rb)

No `let`, no `mut`. A local variable is born on its **first assignment**, and it
can always be reassigned, even to another type (variables don't have types,
values do).

```ruby
my_var = 23
my_var = 5                  # fine, there is no `mut`
my_var = "now I'm a string" # also fine

a, b = 1, 2
a, b = b, a                 # parallel assignment = swap

ghost = 1 if false          # the parser saw it, so it exists...
ghost                       # => nil
```

Constants start with an **uppercase letter** (`MAX_PLAYERS`, and also class and
module names like `String`):

```ruby
MAX_PLAYERS = 4
# MAX_PLAYERS = 5   # allowed, but warns: already initialized constant
# def foo; BAR = 1; end # SyntaxError: dynamic constant assignment

names = %w[ana bob].freeze
names << "carl"     # FrozenError
```

- A constant protects the **name**, not the object. To protect the object, `freeze` it.
- Instance variables (`@name`) don't need declaring: an unset one just reads as `nil`.
- `defined?(x)` returns `"local-variable"`, `"constant"`... or `nil`.

[Back to top](#learning-ruby)

## 2. Scopes

> Lesson file: [`src/classes/basic/2_scopes.rb`](src/classes/basic/2_scopes.rb)

The **first character** of the name tells you the kind of variable:

| Name | Kind | Lives in |
| --- | --- | --- |
| `name` | local | the current scope |
| `@name` | instance | the current object (`self`) |
| `@@name` | class | the class, its instances **and its subclasses** |
| `$name` | global | everywhere (avoid them) |

### def is a scope gate

`def`, `class` and `module` open a brand new, **empty** scope. Blocks don't:
they see (and change) the locals around them.

```ruby
greeting = "hi"

def self.read_outer
  greeting   # NameError: a def can't see outer locals
end

total = 0
[1, 2, 3].each { |n| total += n } # blocks are closures
total # => 6

[1].each do |x; y|  # `; y` = block-local, never touches an outer `y`
  y = x * 100
end
```

### @@ vs class-level @

`@@count` is shared with **every subclass** (usually a surprise). A `@count`
written in the class body belongs only to that class object. Subclasses don't
inherit it: they read `nil` until they set their own. Prefer the second one:

```ruby
class Robot
  @built = 0

  class << self
    attr_reader :built
    def build! = @built += 1
  end
end

class Drone < Robot
  @built = 0 # its own counter
end
```

[Back to top](#learning-ruby)

## 3. Scalar Types

> Lesson file: [`src/classes/basic/3_scalar_types.rb`](src/classes/basic/3_scalar_types.rb)

No `i8..i128`, no primitives: **everything is an object**, even `1` and `nil`
(`1 + 2` is just `1.+(2)`).

| Type | Example | Notes |
| --- | --- | --- |
| `Integer` | `42`, `1_000`, `0xff`, `0b101` | arbitrary precision, **never overflows** (`2**100` just works) |
| `Float` | `3.14` | IEEE 754 double, like `f64` |
| `Rational` | `1/3r` | exact fractions: `1/10r + 2/10r == 3/10r` |
| `Complex` | `2 + 3i` | |
| `TrueClass` / `FalseClass` | `true`, `false` | no `Boolean` class |
| `NilClass` | `nil` | the single "nothing" value |

```ruby
7 / 2       # => 3    integer division, like Rust
-7 / 2      # => -4   but rounds toward -infinity (Rust gives -3)
7.fdiv(2)   # => 3.5
17.divmod(5) # => [3, 2]
1 / 0       # ZeroDivisionError (1 / 0.0 is Infinity)

Integer("42")   # => 42, strict: Integer("42abc") raises ArgumentError
"42abc".to_i    # => 42, lenient: "abc".to_i is 0 (hides bad input!)
```

### Truthiness

Only **`nil` and `false`** are falsy. `0`, `""`, `[]` and `{}` are all truthy.
To check for "empty" or "zero", ask: `"".empty?`, `0.zero?`. `!!value` turns
anything into a real boolean.

[Back to top](#learning-ruby)

## 4. Strings and Symbols

> Lesson file: [`src/classes/basic/4_strings_and_symbols.rb`](src/classes/basic/4_strings_and_symbols.rb)

One `String` type (no `&str` vs `String`). Double quotes interpolate and
understand escapes, single quotes are literal:

```ruby
name = "Ruby"
"Hello, #{name}!"   # => "Hello, Ruby!"
'Hello, #{name}!'   # => "Hello, \#{name}!" (literal)

poem = <<~TEXT      # heredoc, `~` strips the common indentation
  Roses are red,
    #{name} is too.
TEXT
```

### Frozen literals

With `# frozen_string_literal: true` at the top of the file (every file here
has it), literals are frozen, like a `&'static str`. Need a mutable one?

```ruby
literal = "abc"
literal << "d"          # FrozenError
literal.upcase          # fine: non-bang methods return a NEW string

buffer = +""            # unary plus = unfrozen copy
buffer << "a" << "b"
copy = literal.dup
built = String.new("x")
```

### Common methods

```ruby
"  hi  ".strip               # "hi"
"a,b,c".split(",")           # ["a", "b", "c"]
"a-a-a".sub("a", "b")        # "b-a-a" (first)
"a-a-a".gsub("a", "b")       # "b-b-b" (all, also takes a regex + block)
"ruby".include?("ub")        # true (also start_with?, end_with?)
"language"[0, 3]             # "lan"
"language"[3..]              # "guage"
"language"[100]              # nil, not a panic

format("pi = %.2f", Math::PI) # "pi = 3.14", like format!
"%03d" % 7                    # "007"
```

### Symbols

`:status` is an interned, frozen name: every `:status` in the program is the
**same object**. Used for hash keys, method names and options.

```ruby
"status".to_sym   # :status
:status.to_s      # "status"
:hi == "hi"       # false! a symbol is never equal to a string
```

- `==` compares contents, `equal?` compares identity (same object).
- `"hello".casecmp?("HELLO")` for case-insensitive comparison.

[Back to top](#learning-ruby)

## 5. Arrays

> Lesson file: [`src/classes/basic/5_arrays.rb`](src/classes/basic/5_arrays.rb)

A Ruby `Array` is closer to `Vec<T>` (growable) and, like JS, can **mix types**.

```ruby
mixed = [1, "two", :three, nil, [5]]
%w[a b c]               # ["a", "b", "c"]
%i[a b]                 # [:a, :b]

Array.new(3, [])        # TRAP: the SAME array in every slot
Array.new(3) { [] }     # fresh array per slot
Array.new(3) { |i| i * i } # [0, 1, 4]
```

### Indexing

```ruby
letters = %w[a b c d e]
letters[-1]          # "e"
letters[10]          # nil (no panic)
letters.fetch(10)    # IndexError, when a missing index is a bug
letters[1, 2]        # ["b", "c"] (start, length)
letters[1..]         # ["b", "c", "d", "e"]
letters.take(2)      # ["a", "b"]
letters.drop(3)      # ["d", "e"]
```

### Adding and removing

| Method | What it does |
| --- | --- |
| `push(x)` / `<< x` | adds to the end |
| `pop` | removes from the end |
| `shift` / `unshift(x)` | removes / adds at the front |
| `insert(i, x)` | adds at index |
| `delete(x)` / `delete_at(i)` | removes by value / by index |
| `compact`, `flatten`, `uniq`, `sort`, `reverse` | return a new array |

### Bang vs non-bang

`sort` returns a new array, `sort!` changes the receiver. Careful: some bang
methods return `nil` when nothing changed (`[1, 2].uniq!` is `nil`), so don't
chain them.

### Destructuring and splat

```ruby
first, *rest = [1, 2, 3]   # 1, [2, 3]   (Rust: [first, rest @ ..])
*init, tail = [1, 2, 3]    # [1, 2], 3
a, b, c = [1, 2]           # c is nil
[0, *rest, 4]              # [0, 2, 3, 4]

[1, 2, 3, 4] & [3, 4, 5]   # [3, 4]       intersection
[1, 2, 3, 4] | [3, 4, 5]   # [1, 2, 3, 4, 5] union
[1, 2, 3, 4] - [3, 4, 5]   # [1, 2]       difference
%w[a b].zip([1, 2]).to_h   # {"a" => 1, "b" => 2}
```

[Back to top](#learning-ruby)

## 6. Hashes

> Lesson file: [`src/classes/basic/6_hashes.rb`](src/classes/basic/6_hashes.rb)

A `Hash` is the `HashMap`, but it **remembers insertion order**.

```ruby
user = { name: "Ana", age: 30 }   # `name:` = SYMBOL key (:name => "Ana")
scores = { "math" => 9, 42 => "answer" } # other keys need the "hash rocket"

user[:name]     # "Ana"
user["name"]    # nil! :name and "name" are different keys
user[:email]    # nil
user.fetch(:email)          # KeyError
user.fetch(:email, "none")  # "none"
user.key?(:age)             # true
```

### Default values

```ruby
counts = Hash.new(0)               # missing keys read as 0
"banana".each_char { |c| counts[c] += 1 }

broken = Hash.new([])              # TRAP: one shared array, keys never stored
groups = Hash.new { |hash, key| hash[key] = [] } # the fix: fresh + stored
groups[:a] << 1
```

### Iterating and transforming

```ruby
prices = { apple: 2, pear: 3, kiwi: 5 }

prices.each { |fruit, price| puts "#{fruit}: #{price}" }
prices.map { |fruit, price| [fruit, price * 2] }.to_h # map returns an ARRAY
prices.transform_values { |price| price * 10 }
prices.transform_keys(&:to_s)
prices.select { |_, price| price > 3 }  # {kiwi: 5}, select/reject keep a Hash
prices.min_by { |_, price| price }      # [:apple, 2]
```

### dig, merge and shorthand

```ruby
config = { db: { hosts: ["primary", "replica"] } }
config.dig(:db, :hosts, 1)  # "replica" (like JS ?.)
config.dig(:cache, :ttl)    # nil, while config[:cache][:ttl] raises

defaults = { color: "red", size: 1 }
defaults.merge(size: 3)                          # right side wins
defaults.merge(size: 3) { |_key, old, new| old + new } # you decide conflicts

x = 1
y = 2
{ x:, y: }   # {x: 1, y: 2}, like JS { x, y }
```

[Back to top](#learning-ruby)

## 7. Ranges

> Lesson file: [`src/classes/basic/7_ranges.rb`](src/classes/basic/7_ranges.rb)

Careful, the dots mean the **opposite** of Rust:

| Ruby | Rust | Values |
| --- | --- | --- |
| `1..5` | `1..=5` | 1, 2, 3, 4, 5 |
| `1...5` | `1..5` | 1, 2, 3, 4 |

```ruby
(1..1_000_000_000).sum   # instant: ranges are lazy (it's math, not a loop)

(1..5).include?(2.5)     # true, it compares with the bounds
("a".."e").include?("bb") # false, walks a, b, c...
("a".."e").cover?("bb")   # true, only compares with the bounds

(18..)                   # endless: 18 or more
(..17)                   # beginless: 17 or less (can't iterate it)

(0..10).step(5).to_a     # [0, 5, 10]
5.downto(3).to_a         # [5, 4, 3]  ((5..3) is empty!)
(1.0..2.0).step(0.5).to_a # floats need a step to iterate
12.clamp(1..7)           # 7
```

`case` compares with `===`, so ranges are great in `when`:

```ruby
case age
when 0..12 then "child"
when 13...18 then "teen"
when 18.. then "adult"
else "invalid"
end
```

Infinite ranges + `lazy` = only computes what you ask for (like a Rust iterator chain):

```ruby
(1..Float::INFINITY).lazy.map { |n| n * 2 }.select { |n| (n % 3).zero? }.first(3)
# => [6, 12, 18]
```

[Back to top](#learning-ruby)

## 8. Objects and References

> Lesson file: [`src/classes/basic/8_objects_and_references.rb`](src/classes/basic/8_objects_and_references.rb)

No Copy, no Move, no borrow checker. Every variable is a **reference to an
object** (think `Rc<RefCell<T>>` everywhere, or JS objects). Assigning just adds
one more name to the same object.

```ruby
a = +"hello"
b = a            # in Rust this would MOVE. Here both names are valid
b << " world"
a                # "hello world", same object
b = +"other"     # re-points only b
```

Passing to a method passes the reference: **mutating** the parameter changes the
caller's object, **reassigning** it only changes the method's local name.

Small integers, `nil`, `true`, `false` and symbols are **immediate** values:
immutable and unique, so sharing them feels like Rust's Copy.

### ==, eql? and equal?

| Method | Means | Example |
| --- | --- | --- |
| `==` | same value (with numeric conversion) | `1 == 1.0` is true |
| `eql?` | same value **and** type (used by Hash keys) | `1.eql?(1.0)` is false |
| `equal?` | same object (identity) | `[1].equal?([1])` is false |

### Copies

```ruby
copy = obj.dup     # shallow copy, unfrozen, drops singleton methods
copy = obj.clone   # shallow copy, keeps frozen state and singleton methods

grid = [[1, 2], [3, 4]]
grid.dup[0] << 99                        # changes grid[0] too (shallow!)
deep = Marshal.load(Marshal.dump(grid))  # deep copy (plain data only)
```

### freeze

Ruby's closest thing to immutable-by-default. Also **shallow**, and there is no
unfreeze (make a `dup` instead).

```ruby
config = { env: "prod" }.freeze
config[:env] = "dev"   # FrozenError
```

[Back to top](#learning-ruby)

## 9. Methods

> Lesson file: [`src/classes/basic/9_methods.rb`](src/classes/basic/9_methods.rb)

No type annotations, the **last expression is the return value** (like a Rust
block without `;`) and parentheses are optional.

```ruby
def add(a, b)
  a + b
end

def safe_divide(a, b)
  return nil if b.zero?   # `return` is for early exits
  a / b
end

def greet(name, greeting = "Hello") = "#{greeting}, #{name}!" # endless method

def measure(value, unit:, precision: 1)  # keyword args: required and optional
  "#{value.round(precision)} #{unit}"
end

measure(3.14159, precision: 2, unit: "cm") # any order
add(1)  # ArgumentError at RUNTIME (no compiler to catch it)
```

### Splat, double splat, block, forwarding

```ruby
def collect(first, *rest, **options) = [first, rest, options]
collect(1, 2, 3, debug: true)   # [1, [2, 3], {debug: true}]
collect(1, *[2, 3], **{ a: 1 }) # spread at the call site

def twice(&block) = [block.call(1), block.call(2)]
def forward(...) = collect(...) # forwards everything

smallest, largest = [3, 9, 1].minmax # "multiple returns" are just an Array
```

### Conventions

- `adult?` returns a boolean, `shout!` is the "dangerous" version (mutates or raises).
- Ruby 3.4+: `[1, 2, 3].map { it * 2 }`, `it` is the implicit block param (older: `_1`).
- Methods are objects: `method(:add).arity` is `2`, `method(:greet).arity` is
  `-2` (negative = has optional args), and `.parameters` lists them.

[Back to top](#learning-ruby)

## 10. Flow Control

> Lesson file: [`src/classes/basic/10_flow_control.rb`](src/classes/basic/10_flow_control.rb)

Almost everything is an **expression**, like in Rust.

### if / unless / modifiers

```ruby
feeling =
  if temperature > 30
    "hot"
  elsif temperature > 15   # elsif, not "else if"
    "nice"
  else
    "cold"
  end

log << "guest" unless logged_in   # modifiers, great for guard clauses
age >= 18 ? "adult" : "minor"
```

### case / when uses ===

Each class defines `===` in a useful way: `Range` checks inclusion, `Class`
checks `is_a?`, `Regexp` checks a match and a `Proc` gets called.

```ruby
case value
when 0 then "zero"
when 1..9 then "digit"
when ->(n) { n.is_a?(Integer) && n.negative? } then "negative"
when Integer, Float then "big number"   # comma = or
when /\A\d+\z/ then "numeric string"
else "something else"
end
```

### Loops

```ruby
count += 1 while count < 3
count -= 1 until count.zero?

result = loop do             # Rust's loop, `break value` returns a value
  n += 1
  break n * n if n * n > 50
end

(1..10).each do |i|
  next if i.even?            # JS continue
  break if i > 7
end
```

`for x in 1..3` exists, but the variable **leaks** after the loop. Use `each`.

### Operators that bite

```ruby
loose = true and false  # TRAP: `and` binds looser than `=`, so loose is true
nil || "default"        # "default" (returns an operand, like JS)
name&.upcase            # safe navigation, JS ?.
cache ||= "computed"    # assign if nil or false (also replaces false!)
```

[Back to top](#learning-ruby)

## 11. Pattern Matching

> Lesson file: [`src/classes/basic/11_pattern_matching.rb`](src/classes/basic/11_pattern_matching.rb)

`case/in` is Ruby's `match`: it checks the **shape** of a value and binds
variables. No branch matched and no `else`? `NoMatchingPatternError` (Rust
refuses to compile, Ruby raises at runtime).

```ruby
case value
in 0 then "zero"
in Integer | Float => n if n.negative? then "negative #{n}" # |, bind, guard
in 1..9 then "digit"
in String then "text"
in nil then "nothing"
else "other"
end
```

### Arrays and hashes

```ruby
case [1, 2, 3, 4]
in [first, *rest]          # rest = [2, 3, 4]
end

case [3, "a", :key, 7]
in [*, Symbol => found, *post] # find pattern: search anywhere
end

case { name: "Ana", age: 30, role: :admin }
in { name: String => name, age: Integer => age } # extra keys are allowed
end

case user
in { role:, **rest }       # `role:` binds a variable called role
end

user in { name: String, **nil } # **nil = no other keys allowed
```

### Pin, `in` and `=>`

```ruby
expected = 5
5 in ^expected            # true: ^ compares instead of binding
[2, 2] in [a, ^a]         # reuse a value from the same pattern

{ status: 200 } in { status: 200..299 } # boolean test
config => { host:, port: } # destructure or raise (think let + unwrap)
```

### Your own classes

Define `deconstruct` (array patterns) and `deconstruct_keys` (hash patterns).
`Struct` and `Data` already have both.

```ruby
class Point
  def deconstruct = [x, y]
  def deconstruct_keys(_keys) = { x: x, y: y }
end

point in Point[x, y]            # array style
point in Point(x: 1, y: Integer) # hash style (checks Point === point first)
```

[Back to top](#learning-ruby)

## 12. Iterators

> Lesson file: [`src/classes/basic/12_iterators.rb`](src/classes/basic/12_iterators.rb)

You almost never write index loops. Collections take **blocks**
(`{ |x| ... }` or `do |x| ... end`), like Rust's iterator adapters. Most come
from `Enumerable`, so they work on arrays, hashes, ranges...

```ruby
numbers = [1, 2, 3, 4, 5, 6]

numbers.each { |n| puts n }        # side effects, returns numbers
numbers.map { |n| n * n }          # new array
%w[a b].map(&:upcase)              # &:name = "call this method"
numbers.select(&:even?)            # [2, 4, 6] (alias filter)
numbers.reject(&:even?)            # [1, 3, 5]
numbers.find { |n| n > 3 }         # 4, or nil (Rust returns Option)
evens, odds = numbers.partition(&:even?)
numbers.take_while { |n| n < 3 }   # [1, 2]
numbers.any? { |n| n > 5 }         # also all?, none?, count
numbers.all?(Integer)              # a pattern argument uses ===
```

### Reducing

```ruby
numbers.reduce(:+)                       # 21 (alias inject)
numbers.inject(1) { |product, n| product * n } # 720
[].reduce(:+)                            # nil, so pass a start: [].reduce(0, :+)
numbers.sum { |n| n * 2 }                # 42
```

### Indexes, accumulators, grouping

```ruby
%w[a b].each_with_index { |letter, i| }
%w[a b].map.with_index(1) { |letter, i| "#{i}.#{letter}" } # ["1.a", "2.b"]
%w[ruby js].each_with_object({}) { |word, acc| acc[word] = word.length }

3.times { |i| }      # 0, 1, 2
1.upto(3) { |i| }    # 1, 2, 3
3.downto(1) { |i| }  # 3, 2, 1

words = %w[pear fig apple kiwi fig]
words.group_by(&:length)          # {4 => ["pear", "kiwi"], 3 => [...], 5 => [...]}
words.tally                       # {"pear" => 1, "fig" => 2, ...}
words.sort_by { |w| [w.length, w] } # arrays compare element by element
words.max_by(&:length)            # "apple"
[1, 2].flat_map { |n| [n, n] }    # [1, 1, 2, 2]
```

> No block? You get an `Enumerator`: `numbers.each.next # => 1` (more in class 23).

[Back to top](#learning-ruby)

## 13. Exceptions

> Lesson file: [`src/classes/basic/13_exceptions.rb`](src/classes/basic/13_exceptions.rb)

No `Result`: Ruby (like JS) **raises** and unwinds the stack until someone
rescues. `begin/rescue/ensure` is `try/catch/finally`.

```ruby
begin
  raise ArgumentError, "bad"
rescue ZeroDivisionError, TypeError   # several classes
  :math
rescue ArgumentError => e             # bind the exception
  puts e.message
else
  # only if nothing was raised
ensure
  # ALWAYS runs
end

number = begin
  Integer("oops")
rescue ArgumentError
  0                                   # begin is an expression too
end
```

### StandardError vs Exception

A bare `rescue` (or `rescue => e`) only catches `StandardError`. Things like
`Interrupt` (Ctrl-C), `SystemExit` (`exit`) and `NotImplementedError` are
**not** under it, so they keep going. Custom errors inherit from `StandardError`:

```ruby
class ValidationError < StandardError
  attr_reader :field

  def initialize(field, message = "#{field} is invalid")
    @field = field
    super(message)
  end
end

raise ValidationError, :email
raise "message"   # a bare string makes a RuntimeError
```

### Re-raise, cause, retry

- A bare `raise` inside `rescue` re-raises the current exception.
- Raising a new error inside `rescue` keeps the original in `error.cause`.
- `retry` re-runs the `begin` block (always cap the attempts!).
- A method body is an implicit `begin`: `def x ... rescue ... ensure ... end`.
- `ensure` runs even on an early `return` (its own value is ignored).

### Not about errors

```ruby
found = catch(:found) do       # throw/catch = non-local exit, not an error
  [[1, 2], [3, 4]].each { |row| row.each { |n| throw :found, n if n > 2 } }
  nil
end

Integer("x", exception: false) # nil instead of raising
```

[Back to top](#learning-ruby)

## 14. Classes

> Lesson file: [`src/classes/basic/14_classes.rb`](src/classes/basic/14_classes.rb)

Unlike a Rust struct, a class's fields (instance variables) are **always
private**. The outside only talks to the object by calling methods.

```ruby
class Account
  attr_reader :owner      # def owner = @owner
  attr_accessor :nickname # reader + writer

  def self.open(owner)    # class method, like Account::open in Rust
    new(owner, 0)
  end

  def initialize(owner, balance) # `new` allocates and calls initialize
    @owner = owner
    @balance = balance
  end

  def deposit(amount)
    self.balance = balance + amount # `self.` needed, or it'd be a local
    self                            # allows chaining
  end

  def richer_than?(other) = balance > other.balance
  def to_s = "#{owner}'s account"   # used by "#{}" and puts
  def inspect = "#<Account owner=#{owner.inspect}>" # used by p

  protected

  attr_reader :balance  # callable on OTHER Accounts, from inside Account

  private

  attr_writer :balance  # only without an explicit receiver
end
```

- `ana.send(:secret_pin)` ignores visibility, `public_send` respects it (prefer it).
- Class-level state: a `@created` in the class body + `class << self; attr_reader :created; end`.
- By default `==` means "same object". For value objects override `==`, and
  also `eql?` + `hash` so they work as Hash keys:

```ruby
def ==(other) = other.is_a?(Color) && name == other.name
alias eql? ==
def hash = [Color, name].hash
```

[Back to top](#learning-ruby)

## 15. Inheritance

> Lesson file: [`src/classes/basic/15_inheritance.rb`](src/classes/basic/15_inheritance.rb)

Rust has no inheritance, Ruby has **single** inheritance (one parent only).
Sharing behaviour across unrelated classes is done with mixins (class 24).

```ruby
class Animal
  def initialize(name) = @name = name
  def speak = "..."
  def describe = "#{@name} says #{speak}" # calls the overridden speak
  def legs = raise(NotImplementedError, "#{self.class} must implement legs")
end

class Dog < Animal
  def initialize(name, breed)
    super(name)        # call the parent with exactly these args
    @breed = breed
  end

  def speak = "Woof"
end

class Puppy < Dog
  def speak = "#{super}!" # extends the parent's result
end
```

### Three flavours of super

| Call | Passes |
| --- | --- |
| `super` | the **same** arguments this method received |
| `super()` | nothing (the parent's defaults kick in) |
| `super(x)` | exactly `x` |

- No `abstract` keyword: raise `NotImplementedError` (careful, a bare `rescue`
  doesn't catch it, it's not a `StandardError`).
- Private methods are inherited and callable without a receiver.
- `Puppy.ancestors` = the lookup order `[Puppy, Dog, Animal, Object, ..., Kernel, BasicObject]`.
- `bit.method(:legs).owner` tells you where a method was found.
- `is_a?` / `kind_of?` follow the chain, `instance_of?` is exact. `Puppy < Animal` is `true`.

[Back to top](#learning-ruby)

## 16. Modules as Namespaces

> Lesson file: [`src/classes/basic/16_modules.rb`](src/classes/basic/16_modules.rb) · Files it loads: [`src/modules/`](src/modules/)

A module groups methods and constants and **can't be instantiated**. Here it
plays the role of Rust's `mod`. Big difference: in Rust a file **is** a module,
in Ruby a file is just code, the `module` keyword creates the namespace.

```ruby
require_relative "../../modules/fruit" # loads a file once (2nd call returns false)

Fruit.fruit_module    # a `def self.` method on the module
Fruit::Apple.apple    # :: reaches into a namespace
Fruit::SEASON         # constants too

deep = Path::To::Deep # Rust's `use x as y` = just assign it
deep.call
```

### private_constant

```ruby
module Fruit
  RECIPE = "fruit salad"
  private_constant :RECIPE  # like a non-pub item
  def self.recipe = RECIPE  # fine inside
end

Fruit::RECIPE # NameError: private constant
```

### Nested vs compact style

A bare constant is looked up in the **lexical** scope first (the `module`
keywords around the code, see `Module.nesting`):

```ruby
module Fruit
  class Apple
    def self.season = SEASON        # nested: finds Fruit::SEASON
  end
end

class Fruit::Orange
  def self.season = Fruit::SEASON   # compact: Fruit is NOT lexical, needs the prefix
end
```

> Because of that surprise, the nested style is the safer default.
> `::String` (leading `::`) means "start at the top level", useful when a module
> shadows a top-level constant.

[Back to top](#learning-ruby)

## 17. Struct and Data

> Lesson file: [`src/classes/basic/17_struct_and_data.rb`](src/classes/basic/17_struct_and_data.rb)

A class just for a few named fields is tedious. `Struct` and `Data` generate
`initialize`, readers, `==`, `eql?`/`hash`, `to_h`, `inspect` and pattern
matching, like `#[derive(Debug, PartialEq, Clone)]`.

### Struct (mutable)

```ruby
Point = Struct.new(:x, :y) do
  def to_s = "(#{x}, #{y})"  # the block is the class body
end

point = Point.new(3, 4)      # or Point.new(x: 3, y: 4)
point.x = 10                 # setters for everything
point[:y] = 20               # index by name or position
Point.new(1).y               # nil: missing members are nil
Point.new(1, 2) == Point.new(1, 2) # true, compared by value
x, y = *point

Options = Struct.new(:verbose, :color, keyword_init: true) # keywords only
```

### Data (immutable, Ruby 3.2+)

```ruby
Coordinates = Data.define(:lat, :lng)

home = Coordinates.new(lat: 38.7, lng: -9.1) # or positional
home.lat = 0             # NoMethodError: no setters, and it's frozen
Coordinates.new(38.7)    # ArgumentError: every member is required
moved = home.with(lng: 0.0) # modified copy, like Rust's { lng: 0.0, ..home }

home => Coordinates(lat:, lng: Float => lng)
```

- **Data**: the default for "a bag of named fields" (money, coordinates, events).
- **Struct**: when you really need mutation or optional positional fields.
- **A class**: real behaviour, invariants or private state.

[Back to top](#learning-ruby)

---

# Blocks

## 18. Blocks and Yield

> Lesson file: [`src/classes/blocks/blocks_and_yield.rb`](src/classes/blocks/blocks_and_yield.rb)

A block is a chunk of code passed to a method call, like passing a closure as
the last argument. The difference: **every** method can receive one implicit
block without declaring it, and runs it with `yield`.

```ruby
[1, 2, 3].map { |n| n * 2 }   # { } for one-liners

[1, 2, 3].map do |n|          # do/end for multi-line
  n * 2
end

def twice(value)
  return value unless block_given? # yield without a block = LocalJumpError
  yield(yield(value) / 2)
end

twice(3) { |n| n * 2 } # 6
```

> Precedence trap: without parentheses, `{ }` goes to the **closest** call
> (`foo [1, 2].map { }` gives the block to `map`), `do/end` to the
> **outermost** one (`foo`).

### Block arguments

Blocks are lenient: missing args become `nil`, extra ones are dropped. A single
array is destructured automatically, that's why `|key, value|` works on hashes.

```ruby
{ a: 1, b: 2 }.map { |key, value| "#{key}=#{value}" }
[[1, [2, 3]]].map { |a, (b, c)| a + b + c }   # nested destructuring
[[1, 2], [3, 4]].map { _1 + _2 }              # numbered params
%w[a b].map { it.upcase }                     # `it` (3.4+), never destructures
```

### next and break

```ruby
[1, 2, 3].map do |n|
  next "skip" if n == 2   # ends THIS block call, `next value` = its result
  "n#{n}"
end                       # ["n1", "skip", "n3"]

[5, 8, 11].each { |n| break n if n.even? } # stops the whole method: 8
```

> `return` inside a block returns from the **enclosing method**, not the block.

[Back to top](#learning-ruby)

## 19. Procs

> Lesson file: [`src/classes/blocks/procs.rb`](src/classes/blocks/procs.rb)

A block is not an object. A `Proc` is a block **wrapped in an object**, so you
can store it and call it later (like a `Box<dyn Fn>`).

```ruby
double = Proc.new { |n| n * 2 }
triple = proc { |n| n * 3 }

double.call(5)   # 10
double.(5)       # 10
double[5]        # 10
proc(&:even?) === 4 # true, so procs work in `case/when`
```

### &block: block to Proc and back

```ruby
def capture(&block) = block   # trailing &name = the block as a Proc (or nil)

saved = capture { |name| "hello #{name}" }
saved.call("ana")             # "hello ana"

[1, 2, 3].map(&double)        # & at the call site = Proc back into a block
```

### Lenient arguments

Procs behave like blocks: missing args are `nil`, extras are dropped, a single
array is splatted.

```ruby
pair = proc { |a, b| [a, b] }
pair.call(1)        # [1, nil]
pair.call(1, 2, 3)  # [1, 2]
pair.call([1, 2])   # [1, 2]
```

- `arity`: `proc { |a| }.arity` is `1`, `proc { |*all| }.arity` is `-1`
  (negative = variable).
- A lambda is the **strict** kind of Proc: same class, `lambda?` is `true`.

[Back to top](#learning-ruby)

## 20. Lambdas

> Lesson file: [`src/classes/blocks/lambdas.rb`](src/classes/blocks/lambdas.rb)

A lambda is a Proc that behaves like a **method**: strict arguments, and
`return` only leaves the lambda. The closest thing to a Rust closure.

```ruby
add = ->(a, b) { a + b }       # "stabby lambda"
mul = lambda { |a, b| a * b }

add.(2, 3)       # 5
add.call(1)      # ArgumentError (a proc would give [1, nil])
add.call([1, 2]) # ArgumentError: no auto-splat
add.call(*[1, 2]) # 3
```

### return: lambda vs proc

```ruby
def lambda_return
  result = -> { return :lambda_returned }.call
  [result, :after_call]     # keeps running
end

def proc_return
  proc { return :proc_returned }.call
  :never_reached            # return left the WHOLE method
end
```

> A proc with `return` called after its method finished raises
> `LocalJumpError`. Use `next` to leave a block or proc early.

### Currying and signatures

```ruby
add3 = ->(a, b, c) { a + b + c }
add3.curry[1][2][3]     # 6
add_ten = add3.curry[4][6]
add_ten[5]              # 15

greet = ->(name, greeting: "Hello") { "#{greeting}, #{name}!" }
power = ->(base, exp = 2) { base**exp }  # defaults, keywords, splats: all work
```

[Back to top](#learning-ruby)

## 21. Closures

> Lesson file: [`src/classes/blocks/closures.rb`](src/classes/blocks/closures.rb)

Blocks, procs and lambdas remember the locals around them. No borrow vs
`move` choice like in Rust: Ruby always captures **the variable itself**, by
reference (like JS).

```ruby
x = 1
read_x = -> { x }
x = 2
read_x.call       # 2, it sees the variable, not a copy

bump_x = -> { x += 10 }
bump_x.call
x                 # 12, it can change the outer variable
```

### Counter factory

Each method call has its own locals, so each set of lambdas gets private state:

```ruby
def make_counter(start: 0)
  count = start
  {
    increment: -> { count += 1 },
    value: -> { count },
    reset: -> { count = 0 }
  }
end
```

- Each block iteration gets fresh locals: `[1, 2, 3].map { |n| -> { n * 10 } }`
  keeps 10, 20, 30 (no JS `var` pitfall).
- `some_proc.binding` is the captured scope as an object:
  `local_variable_get` / `local_variable_set` read and **change** the real variable.
- `def` is a scope gate, `define_method` takes a block, so it's a closure:

```ruby
greeting = "Hola"
Greeter.define_method(:greet) { |name| "#{greeting}, #{name}" } # sees greeting
```

[Back to top](#learning-ruby)

## 22. Method Objects

> Lesson file: [`src/classes/blocks/method_objects.rb`](src/classes/blocks/method_objects.rb)

In JS `obj.fn` gives you the function. In Ruby `obj.fn` **calls** it. To get a
method as a value, ask for it with `method(:name)`.

```ruby
boiling = Temperature.new(100)
to_f = boiling.method(:to_fahrenheit) # a Method, bound to boiling
to_f.call       # 212
to_f.receiver   # boiling
to_f.owner      # Temperature
method(:puts).owner # Kernel

[1, 2, 3].map(&method(:increment)) # a Method works as a block
%w[a b].map(&:upcase)              # Symbol#to_proc does the same trick
[1, 2, 3, 4].reduce(&:+)           # 10
```

### Composition

```ruby
double = ->(n) { n * 2 }
inc = method(:increment)

(double >> inc).call(5)  # 11: first double, then inc (a pipeline)
(double << inc).call(5)  # 12: first inc, then double (math style f(g(x)))
```

### Unbound methods

```ruby
unbound = Temperature.instance_method(:to_fahrenheit) # no receiver yet
unbound.bind(Temperature.new(0)).call  # 32
unbound.bind_call(Temperature.new(0))  # 32, one step
unbound.bind("text")                   # TypeError: wrong class

Object.instance_method(:class).bind_call(42) # call the original, even if overridden
```

[Back to top](#learning-ruby)

## 23. Enumerators

> Lesson file: [`src/classes/blocks/enumerators.rb`](src/classes/blocks/enumerators.rb)

An `Enumerator` is Ruby's iterator object (Rust's `Iterator`, a JS generator).
Most iteration methods return one when called **without a block**.

```ruby
enum = [10, 20, 30].each
enum.next    # 10
enum.peek    # 20, without consuming
enum.next    # 20
enum.next    # 30
enum.next    # StopIteration (Rust would give None)

enum.rewind
loop { drained << enum.next } # loop rescues StopIteration for you
```

### Generators

```ruby
FIBONACCI = Enumerator.new do |yielder|
  a, b = 0, 1
  loop do
    yielder << a     # pauses here until the next value is asked
    a, b = b, a + b
  end
end

FIBONACCI.first(7) # [0, 1, 1, 2, 3, 5, 8]
```

### Lazy

Normal `select`/`map` build a full array first (forever, on an infinite
source). `lazy` processes one value at a time, like Rust adapters do by default:

```ruby
(1..Float::INFINITY).lazy.select(&:even?).map { |n| n * n }.first(3) # [4, 16, 36]
FIBONACCI.lazy.take(4).to_a  # run it with to_a / force / first(n)
(1..4).lazy.map { |n| n + 1 }.eager # back to a normal Enumerator
```

### Chaining

```ruby
%w[ana bob].each.with_index(1).map { |name, i| "#{i}. #{name}" }
(1..5).each_slice(2).to_a   # [[1, 2], [3, 4], [5]]   chunks
(1..4).each_cons(2).to_a    # [[1, 2], [2, 3], [3, 4]] sliding windows
```

[Back to top](#learning-ruby)

---

# Mixins

## 24. Include and Extend

> Lesson file: [`src/classes/mixins/include_and_extend.rb`](src/classes/mixins/include_and_extend.rb)

Single inheritance, but a module can be **mixed in** to any number of classes.
Close to a Rust trait with default methods, except it's added to the lookup
chain at runtime, not checked at compile time.

```ruby
module Greetable
  def greet = "Hi, I'm #{name}" # expects the class to provide `name`
end

module Countable
  def instances_label = "#{name.split('::').last} objects"
end

class Person
  include Greetable  # instance methods
  extend Countable   # class methods (singleton methods of Person itself)
end

Person.new("Ana").greet  # "Hi, I'm Ana"
Person.instances_label   # "Person objects"

bob.extend(Robot)        # extend ONE object: only bob gets the methods
```

- `include` puts the module right **after** the class: `Person.ancestors` starts
  with `[Person, Greetable, Object]`.
- `extend` modules live in `Person.singleton_class.ancestors`.
- Modules work like interfaces: `ana.is_a?(Greetable)`, `Greetable === ana`.

### module_function

```ruby
module Geometry
  module_function

  def square(n) = n * n
end

Geometry.square(3) # 9, like Math.sqrt
# and a PRIVATE instance method for classes that include Geometry
```

### The included hook

One `include` that adds instance **and** class methods (you'll see this
everywhere in Rails):

```ruby
module Validatable
  def self.included(base)
    base.extend(ClassMethods)
  end

  module ClassMethods
    def validations = @validations ||= []
    def validates(field) = validations << field
  end

  def valid? = self.class.validations.all? { |field| !public_send(field).to_s.empty? }
end

class Signup
  include Validatable
  validates :email
end
```

[Back to top](#learning-ruby)

## 25. Comparable and Enumerable

> Lesson file: [`src/classes/mixins/comparable_and_enumerable.rb`](src/classes/mixins/comparable_and_enumerable.rb)

Implement **one** method, get dozens for free. Like implementing `Ord` or
`Iterator` in Rust.

### Comparable needs <=>

Return `-1`, `0`, `1` (or `nil` if not comparable), like Rust's `Ordering`:

```ruby
class Version
  include Comparable

  def <=>(other)
    return nil unless other.is_a?(Version)
    [major, minor] <=> [other.major, other.minor] # arrays compare element-wise
  end
end

Version.new("1.10") > Version.new("1.9")  # true ("1.10" > "1.9" as strings is false!)
v.between?(low, high)
v.clamp(low, high)
[v2, v1].sort                             # sort, min and max all use <=>
v1 < "2.0"                                # ArgumentError: <=> returned nil
```

### Enumerable needs each

```ruby
class Playlist
  include Enumerable

  def each
    return enum_for(:each) unless block_given? # no block = Enumerator
    @songs.each { |song| yield song }
    self
  end
end

playlist.map(&:length)
playlist.select { |s| s.length == 4 }
playlist.sort
playlist.min_by(&:length)
playlist.reduce(0) { |sum, s| sum + s.length }
playlist.first(2)
playlist.each_slice(2).to_a
playlist.lazy.map(&:upcase).first(2)
playlist.each.with_index(1)               # thanks to enum_for
```

[Back to top](#learning-ruby)

## 26. Prepend

> Lesson file: [`src/classes/mixins/prepend.rb`](src/classes/mixins/prepend.rb)

`include` puts the module **after** the class (the class wins). `prepend` puts
it **before**, so the module runs first and can wrap the original with `super`,
like a decorator or middleware.

```ruby
module Memoize
  def fetch(key)
    @cache ||= {}
    return @cache[key] if @cache.key?(key)
    @cache[key] = super  # calls the next fetch in the chain
  end
end

class Repository
  prepend Memoize
  prepend Logging   # prepended last => runs first

  def fetch(key)    # the "slow" original, knows nothing about logging/caching
    key.to_s.upcase
  end
end

Repository.ancestors.first(3) # [Logging, Memoize, Repository]
```

| | `include Loud` | `prepend Loud` |
| --- | --- | --- |
| ancestors | `[Klass, Loud, ...]` | `[Loud, Klass, ...]` |
| who wins | the class | the module |

> The old way was `alias_method :fetch_without_logging, :fetch` + redefining
> `fetch`. It works, but leaves extra public methods behind.

[Back to top](#learning-ruby)

## 27. Refinements

> Lesson file: [`src/classes/mixins/refinements.rb`](src/classes/mixins/refinements.rb)

Classes are open, so anyone can monkey patch `String`, **globally**.
Refinements are **scoped** monkey patches: they only exist where the code says
`using`, like a Rust extension trait that only works where it's imported.

```ruby
module StringShout
  refine String do
    def shout = "#{upcase}!"
    def length = "refined length: #{super}" # can override, still scoped
  end
end

module Loudspeaker
  using StringShout           # from here to the end of this body
  def self.announce(text) = text.shout
end

Loudspeaker.announce("hello") # "HELLO!"
"hi".shout                    # NoMethodError: not activated here
```

- **Lexical** scope: it depends on where the code is **written**, not who calls it.
- `using` is not allowed inside a method; put it at the top of a file or in a
  class/module body.
- `send(:shout)` and `&:shout` see it, and on Ruby 4.0 `respond_to?` too
  (older Rubies ignored refinements there).
- `Module.used_modules` lists what's active, `StringShout.refinements` inspects them.

[Back to top](#learning-ruby)

---

# Metaprogramming

## 28. Open Classes

> Lesson file: [`src/classes/metaprogramming/open_classes.rb`](src/classes/metaprogramming/open_classes.rb)

In Rust you can only `impl` your own types. In Ruby a class body is just code
that runs: writing `class Point` again **reopens** the same class and keeps
adding to it (like a second `impl Point`).

```ruby
class Point
  attr_reader :x, :y
end

class Point            # same class, not a new one
  def to_s = "(#{x}, #{y})"
end

# class Point < Array; end # TypeError: superclass mismatch
```

Doing it on someone else's class (like `String`) is **monkey patching**:

```ruby
class String
  def yell = "#{upcase}!"
end

"hello".yell  # "HELLO!", on EVERY string in the process
```

The risks:

- Two gems add the same method: the **last one loaded silently wins** (only `-w` warns).
- A patch can replace an existing method (`squeeze`) for the whole program, no error at all.
- Undo with `String.send(:remove_method, :yell)`, or keep the original
  `instance_method` and `define_method` it back (the lesson does that, since all
  lessons share one process).

> The scoped alternative is a refinement (class 27).

[Back to top](#learning-ruby)

## 29. Send and Introspection

> Lesson file: [`src/classes/metaprogramming/send_and_introspection.rb`](src/classes/metaprogramming/send_and_introspection.rb)

Calling a method is **sending a message**, and the name can be computed at
runtime. Rust has no runtime reflection; JS has `obj[name]()`, Ruby goes much
further.

```ruby
account.send(:deposit, 50)          # same as account.deposit(50)
account.send(:secret_pin)           # ignores visibility (tests, not user input!)
account.public_send(:secret_pin)    # NoMethodError: respects visibility, prefer it

account.respond_to?(:deposit)          # true
account.respond_to?(:secret_pin)       # false
account.respond_to?(:secret_pin, true) # true, includes private
```

### Asking an object about itself

```ruby
account.methods                          # everything, including Object/Kernel
Account.instance_methods(false)          # [:deposit, :owner], only its own
Account.private_instance_methods(false)  # [:initialize, :secret_pin], initialize is always private
SavingsAccount.method_defined?(:deposit) # true, inherited counts
Account.private_method_defined?(:secret_pin)

account.instance_variables               # [:@owner, :@balance]
account.instance_variable_get(:@balance)
account.instance_variable_set(:@balance, 0) # pierces encapsulation

SavingsAccount.superclass                # Account
SavingsAccount.ancestors                 # [SavingsAccount, Account, Object, ..., BasicObject]
```

### Dispatch tables

A Hash from commands to method names replaces a big `case`:

```ruby
operations = { "add" => :+, "sub" => :-, "mul" => :* }.freeze
calculate = ->(op, a, b) { operations.fetch(op).then { |name| a.public_send(name, b) } }
calculate.call("add", 2, 3) # 5
```

> `then` pipes a value into a block, like a Rust `.map()` on a single value.

[Back to top](#learning-ruby)

## 30. Define Method

> Lesson file: [`src/classes/metaprogramming/define_method.rb`](src/classes/metaprogramming/define_method.rb)

`def` has a fixed name. `define_method(name) { ... }` is a plain method call:
the name is computed at runtime and the body is a block (a closure). This is
Ruby's "code that writes code", where Rust would use a macro.

```ruby
class Order
  STATUSES = %i[pending paid shipped].freeze

  STATUSES.each do |status|                      # one loop, three methods
    define_method(:"#{status}?") { @status == status }
  end

  define_method(:advance) do |by: 1|             # params and keywords work
    index = STATUSES.index(@status) + by
    @status = STATUSES.fetch(index, STATUSES.last)
  end
end
```

### A hand-written attr_accessor

```ruby
module MyAttr
  def my_attr_accessor(*names)
    names.each do |name|
      ivar = :"@#{name}"
      define_method(name) { instance_variable_get(ivar) }
      define_method(:"#{name}=") { |value| instance_variable_set(ivar, value) }
    end
  end
end

class Product
  extend MyAttr               # its methods become class methods = a "class macro"
  my_attr_accessor :name, :price
end
```

> No magic: `attr_accessor` is just a class method that defines methods (the
> built-in one is written in C and faster, use it in real code).

### define_singleton_method

Adds a method to **one** object (on a class object, that's a class method):

```ruby
lamp.define_singleton_method(:discount) { |percent| price * (100 - percent) / 100 }
klass.define_singleton_method(:build) { new }
```

[Back to top](#learning-ruby)

## 31. Method Missing

> Lesson file: [`src/classes/metaprogramming/method_missing.rb`](src/classes/metaprogramming/method_missing.rb)

When a method isn't found anywhere in the ancestors, Ruby calls
`method_missing(name, *args)`. The default raises `NoMethodError`, but you can
override it (JS's cousin is a `Proxy` `get` trap).

```ruby
class Polite
  def method_missing(name, *args)
    return name.to_s.delete_prefix("shout_").upcase if name.start_with?("shout_")
    super # anything else: keep the normal NoMethodError (or typos return nil!)
  end

  def respond_to_missing?(name, include_private = false) # ALWAYS pair them
    name.start_with?("shout_") || super
  end
end

Polite.new.shout_ruby                 # "RUBY"
Polite.new.respond_to?(:shout_ruby)   # true (false without respond_to_missing?)
Polite.new.method(:shout_ruby).call   # works too
```

Examples in the lesson: a `Recorder < BasicObject` proxy that logs every call
and forwards it with `__send__`, and a `Config` where `config.port` reads
`@values[:port]`.

### Costs, and better tools

- Slower (the whole chain is searched first), invisible to docs and editors,
  easy to get wrong. If the names are known up front, use `define_method`.
- For delegation, the stdlib already has it:

```ruby
require "delegate"
require "forwardable"

SimpleDelegator.new([1, 2, 3]).sum  # forwards everything

class Playlist
  extend Forwardable
  def_delegators :@songs, :size, :first # explicit and faster
end
```

[Back to top](#learning-ruby)

## 32. Eval Family

> Lesson file: [`src/classes/metaprogramming/eval_family.rb`](src/classes/metaprogramming/eval_family.rb)

A block normally runs with the `self` of where it was written. The eval family
runs a block with a **different `self`**. That trick powers Ruby DSLs (RSpec,
Rails routes, Gemfiles). Rust has no way to rebind `self` in a closure.

| Method | `self` inside the block | `def` inside defines |
| --- | --- | --- |
| `obj.instance_eval { }` | `obj` | singleton methods (on a class: class methods) |
| `Klass.class_eval { }` (alias `module_eval`) | `Klass` | instance methods |
| `obj.instance_exec(args) { }` | `obj` | like `instance_eval`, but you pass arguments |

```ruby
wallet.instance_eval { @cents }      # 250, reads a private ivar
account.class_eval do                # reopen a class held in a variable
  def cents = @cents
end
wallet.instance_exec(10) { |extra| @cents + extra } # 260
```

### A small DSL

```ruby
class Html
  def self.build(&) = new.tap { |html| html.instance_eval(&) }.to_s

  def tag(name, content = nil, &block)
    @parts << "<#{name}>"
    content ? text(content) : instance_eval(&block)
    @parts << "</#{name}>"
  end
end

Html.build do
  tag(:div) do
    tag(:h1, title)
    tag(:ul) { %w[blocks procs].each { |item| tag(:li, item) } }
  end
end
```

> The catch: inside the block `self` is the builder, so the **caller's methods**
> aren't reachable (locals are, it's still a closure). Copy them into a local first.

String `eval("code")` exists, but avoid it: code injection, slow, invisible to
tools. Blocks are parsed like normal code. Rare valid use: `binding.eval("secret + 1")`
in debugging tools.

[Back to top](#learning-ruby)

## 33. Singleton Class and Hooks

> Lesson file: [`src/classes/metaprogramming/singleton_and_hooks.rb`](src/classes/metaprogramming/singleton_and_hooks.rb)

Every object has a hidden class of its own, the **singleton class**. Methods for
"just this object" live there, and **class methods are just singleton methods
of a class object**.

```ruby
robot = Robot.new
def robot.greet = "beep"     # only this robot
robot.singleton_methods      # [:greet]
robot.singleton_class.superclass # Robot
5.singleton_class            # TypeError: immediates can't have one

class Robot
  class << self              # opens Robot's singleton class
    def build = new          # same as def self.build
  end
end
```

Subclasses inherit class methods because `Droid.singleton_class.superclass` is
`Robot.singleton_class`.

### Hooks

Ruby calls these when things happen to classes and modules. That's how
libraries register plugins with no config file:

| Hook | Fires when |
| --- | --- |
| `self.inherited(subclass)` | someone writes `class X < Plugin` |
| `self.included(base)` | `include` |
| `self.extended(base)` | `extend` (also on a single object) |
| `self.prepended(base)` | `prepend` |
| `self.method_added(name)` | after each `def` in the class body |

```ruby
class Plugin
  @registry = []

  class << self
    attr_reader :registry

    def inherited(subclass)
      super
      Plugin.registry << subclass
    end
  end
end

class CsvExport < Plugin; end
Plugin.registry # [CsvExport], filled while the file loads
```

[Back to top](#learning-ruby)

---

# Concurrency

## 34. Threads

> Lesson file: [`src/classes/concurrency/threads.rb`](src/classes/concurrency/threads.rb)

`Thread.new { }` starts a native OS thread, like `thread::spawn`. The big
difference is the **GVL** (Global VM Lock): only one thread runs Ruby code at a
time. Threads give you **concurrency** (overlapping waits), not parallelism
for CPU work.

```ruby
thread = Thread.new(2, 3) { |a, b| a * b } # args = the safe way to hand data (like move)
thread.join    # waits, returns the Thread
thread.value   # waits, returns the block's result (handle.join().unwrap())

squares = (1..5).map { |n| Thread.new(n) { |i| i * i } }.map(&:value)
# [1, 4, 9, 16, 25], in thread order, not finish order
```

- `status`: `"run"` / `"sleep"` while alive, `false` when finished, `nil` if it
  died with an exception. Also `alive?`.
- An exception kills only its thread, and is **re-raised** on `join` / `value`
  (Rust gives it as the `Err` of `join()`). `report_on_exception = false`
  silences the default report.
- `Thread.current[:key]` is actually **fiber**-local.
  `thread_variable_get/set` is truly thread-local.

### The GVL: I/O overlaps, CPU doesn't

```ruby
5.times.map { Thread.new { sleep(0.05) } }.each(&:join) # ~0.05s total, not 0.25s
4.times.map { Thread.new { (1..10_000).sum } }.map(&:value) # they take turns
```

> Waiting (sleep, sockets, files, DB) releases the GVL. For real CPU
> parallelism use processes (`fork`) or Ractors (class 39).

[Back to top](#learning-ruby)

## 35. Mutex

> Lesson file: [`src/classes/concurrency/mutex.rb`](src/classes/concurrency/mutex.rb)

The GVL protects the interpreter, **not your data**. Rust won't compile shared
mutation without `Arc<Mutex<T>>`; Ruby lets you write the race.

```ruby
counter = 0
lock = Thread::Mutex.new   # just `Mutex.new` outside the lesson module

workers = 5.times.map do
  Thread.new do
    5.times do
      lock.synchronize do  # locks, runs, ALWAYS unlocks (even on raise)
        value = counter
        sleep(0.001)       # without the lock, other threads overwrite here
        counter = value + 1
      end
    end
  end
end
workers.each(&:join)
counter # 25 (without synchronize, less: lost updates)
```

> Ruby's Mutex is **not tied to the data** like Rust's `Mutex<T>`: nothing stops
> code that forgets to lock.

- `synchronize` returns the block's value: `lock.synchronize { counter * 2 }`.
- `locked?` (anyone holds it?), `owned?` (this thread?), `try_lock` (never
  blocks: `true` or `false`, then you must `unlock` by hand).
- Not reentrant: `lock.synchronize { lock.synchronize { } }` raises `ThreadError`.
  Need that? `require "monitor"` and use `Monitor.new`, which is reentrant.

[Back to top](#learning-ruby)

## 36. Queue

> Lesson file: [`src/classes/concurrency/queue.rb`](src/classes/concurrency/queue.rb)

`Thread::Queue` is a thread-safe FIFO, Ruby's `mpsc` channel. "Share memory by
communicating", the locking is inside the queue.

```ruby
queue = Thread::Queue.new   # `Queue.new` works too

producer = Thread.new do
  3.times { |i| queue << "message #{i}" } # never blocks (tx.send)
  queue.close                             # like dropping the Sender
end

consumer = Thread.new do
  while (message = queue.pop)  # blocks while empty, nil once closed and drained
    puts message               # like `for msg in rx`
  end
end
```

| Call | Rust | Behavior |
| --- | --- | --- |
| `pop` | `recv()` | blocks while empty |
| `pop(true)` | `try_recv()` | `ThreadError` if empty |
| `pop(timeout: 0.5)` | `recv_timeout` | `nil` after the timeout |
| `push` on a closed queue | `send` → `Err` | `ClosedQueueError` |

- Many producers? Just push from many threads (no Sender to clone).
- Careful: `nil` from `pop` means "closed" **or** "timed out", check `closed?`.

### SizedQueue: backpressure

```ruby
bounded = Thread::SizedQueue.new(2) # Rust's mpsc::sync_channel(2)
bounded << :a
bounded << :b
bounded.push(:c, timeout: 0.01)     # full: gives up, returns nil
bounded.push(:c)                    # blocks until someone pops
```

[Back to top](#learning-ruby)

## 37. Condition Variable

> Lesson file: [`src/classes/concurrency/condition_variable.rb`](src/classes/concurrency/condition_variable.rb)

A Mutex protects data; a `ConditionVariable` lets a thread **sleep until the
data reaches some state**, without polling. It's Rust's `Condvar`, always used
with a Mutex.

```ruby
lock = Thread::Mutex.new
cv = Thread::ConditionVariable.new
ready = false

# waiter
lock.synchronize do
  cv.wait(lock) until ready   # unlocks + sleeps, re-locks when woken
end

# notifier
lock.synchronize do
  ready = true
  cv.broadcast                # wake everyone (notify_all)
end
```

- The check **must be a loop** (`until` / `while`), never an `if`: wakeups can
  be spurious and the data may change again before you get the lock back.
- `cv.signal` wakes at most **one** thread (`notify_one`), `cv.broadcast` wakes all.
- `cv.wait(lock, seconds)` gives up after the timeout (`wait_timeout`), but
  returns either way, so check the condition (and the clock) again.
- The lesson builds a **bounded buffer** with two conditions (`not_full` and
  `not_empty`). That's how `SizedQueue` works inside.

[Back to top](#learning-ruby)

## 38. Fibers

> Lesson file: [`src/classes/concurrency/fibers.rb`](src/classes/concurrency/fibers.rb)

A `Fiber` is a coroutine: code that pauses itself and is resumed later, with
its own stack. **Cooperative**: it runs only when resumed and stops only when it
yields, so no races between fibers of the same thread. Closest Rust idea: a
hand-polled `Future`.

```ruby
fiber = Fiber.new do
  Fiber.yield 1     # pause, `resume` returns 1
  Fiber.yield 2
  :done             # the last resume returns the block's value
end

fiber.resume  # 1 (creating it didn't run anything)
fiber.resume  # 2
fiber.resume  # :done
fiber.resume  # FiberError: dead fiber (single-use, like a Future after Ready)
```

Values go both ways: the first `resume(x)` fills the block params, each later
`resume(x)` becomes the return value of the paused `Fiber.yield`:

```ruby
accumulator = Fiber.new do |start|
  total = start
  loop { total += Fiber.yield(total) }
end

accumulator.resume(10) # 10
accumulator.resume(5)  # 15
```

- Fibers are natural generators. In fact an `Enumerator` used with `next`
  runs its block **inside a fiber**.
- Fibers interleave exactly where they yield, every run: deterministic, unlike threads.
- A fiber that never yields (long math, blocking `sleep`) blocks the others.
- Ruby 3.0+: with a **fiber scheduler** (`Fiber.set_scheduler`, e.g. the
  `async` gem), non-blocking fibers switch on I/O, an event loop like tokio.
  Without one, `Fiber.scheduler` is `nil`.

[Back to top](#learning-ruby)

## 39. Ractors

> Lesson file: [`src/classes/concurrency/ractors.rb`](src/classes/concurrency/ractors.rb)

A `Ractor` ("Ruby actor") has its **own GVL**, so ractors really run in
parallel on several cores. The price is **isolation**: no shared mutable
objects, only messages. It's Rust's "shared XOR mutable", checked at runtime.

> The first `Ractor.new` prints `warning: Ractor API is experimental...`. That's
> on purpose: the API changed in Ruby 4.0 (`Ractor.yield` and `Ractor#take` are
> gone, replaced by `Ractor::Port`, `#value` and `#join`), and the lesson uses
> the 4.0 API.

```ruby
Ractor.new(21) { |n| n * 2 }.value   # 42, waits and moves the result to you

outer = [1, 2, 3]
Ractor.new { outer.sum }             # ArgumentError: can't capture outer locals
Ractor.new(outer) { |list| list.sum }.value # pass it as an argument (deep-COPIED)
```

### Shareable objects

Immutable values, frozen strings, classes/modules and **deeply** frozen
structures can be shared by reference. Anything else is copied (or moved).

```ruby
Ractor.shareable?("frozen literal")     # true (magic comment)
Ractor.shareable?([+"inner"].freeze)    # false: frozen, but not deeply
Ractor.make_shareable(config)           # deep-freezes everything
```

> Reading an unshareable constant from a ractor raises `Ractor::IsolationError`,
> which reaches you wrapped in `Ractor::RemoteError` (see `error.cause`).

### Messages

```ruby
echo = Ractor.new { "#{Ractor.receive}-#{Ractor.receive}" }
echo.send("ping")        # every ractor has an inbox
echo << "pong"
echo.value               # "ping-pong"

sink.send(buffer, move: true) # transfer instead of copy (Rust move!)
buffer.size                   # Ractor::MovedError

port = Ractor::Port.new  # a channel: only the creator receives, anyone can send
3.times.map { |id| Ractor.new(port, id) { |out, n| out << [n, n * n] } }
Array.new(3) { port.receive } # mpsc, arrival order not guaranteed
```

The lesson ends with a **parallel map**: one ractor per input computing
Fibonacci, collected with `workers.map(&:value)`.

[Back to top](#learning-ruby)

---

# Extras

## Exercises

> Folder: [`src/exercises/`](src/exercises/)

Small programs to practice. They run when `CURRENT_CLASS` doesn't match any
class, and you pick one with `CURRENT_EXERCISE` in [`src/exercises/index.rb`](src/exercises/index.rb):

```ruby
CURRENT_EXERCISE = "guess the number" # or "factorial", "prime numbers", ...
```

| Exercise | What it practices |
| --- | --- |
| [`factorial`](src/exercises/factorial.rb) | `while`, `each`, `reduce(1, :*)`, `inject`, recursion, `case/in`, big integers |
| [`prime_numbers`](src/exercises/prime_numbers.rb) | `none?`, `all?`, `any?`, `Integer.sqrt`, `step`, sieve of Eratosthenes |
| [`catch_typed_words`](src/exercises/catch_typed_words.rb) | reading input with `gets`, `&.`, `split`, `loop` + `break` |
| [`count_words`](src/exercises/count_words.rb) | `File.foreach`, `flat_map`, `gsub` with `[[:punct:]]`, `tally`, `sort_by`, `rescue Errno::ENOENT` |
| [`guess_the_number`](src/exercises/guess_the_number.rb) | `rand(range)`, `Integer(x, exception: false)`, `<=>` with `case/in`, `loop` |

Reading input, the pattern:

```ruby
line = $stdin.gets                         # the line WITH "\n", or nil at EOF (Ctrl+D)
text = line&.strip.to_s                    # covers both
number = Integer(text, exception: false)   # nil instead of raising on junk
```

> The interactive ones take `input:` as a keyword (default `$stdin`), so the tests can
> feed them a `StringIO`.

[Back to top](#learning-ruby)

## Which one do I use?

A cheat sheet for when I forget everything again 😅

| I need to... | Use |
| --- | --- |
| Pass some code to a method, once | a block + `yield` |
| Store code in a variable, lenient args (behaves like a block) | `proc { }` |
| Store code in a variable, strict args, `return` stays local | `->(x) { }` (lambda) |
| Pass an existing method as a value / block | `method(:name)` / `&method(:name)` |
| Call one method on each element | `&:name` |
| Add instance methods to a class | `include Mod` |
| Add class methods (or methods to one object) | `extend Mod` |
| Wrap a class's methods with `super` (logging, cache) | `prepend Mod` |
| Patch a core class, but only in my file | a refinement + `using` |
| A small immutable value (money, coordinates, events) | `Data.define` |
| A mutable record, or optional positional fields | `Struct.new` |
| Real behaviour, invariants, private state | a `class` |
| Wait on I/O concurrently | `Thread` |
| Pause and resume code, generators, cooperative tasks | `Fiber` (or `Enumerator`) |
| Real CPU parallelism | `Ractor` (or processes) |
| Protect shared data across threads | `Mutex#synchronize` |
| Same, but a locked method calls another locked method | `Monitor` |
| Send data from one thread to another | `Queue` |
| Same, but slow the producer down | `SizedQueue` |
| Sleep until some state changes | `ConditionVariable` + `Mutex` |
| Count things | `Hash.new(0)` or `tally` |
| Group things into lists | `Hash.new { \|h, k\| h[k] = [] }` or `group_by` |
| Side effects for each element | `each` |
| Transform every element | `map` |
| Fold into one value | `reduce` / `sum` |
| Build a Hash (or any object) while iterating | `each_with_object({})` |
| The index too | `each_with_index` / `map.with_index(1)` |
| An infinite or expensive chain | `.lazy` |
| Generate methods whose names I know up front | `define_method` |
| Answer method names nobody can know in advance | `method_missing` + `respond_to_missing?` |
| Forward calls to another object | `Forwardable` / `SimpleDelegator` |

[Back to top](#learning-ruby)

## How to run

You need **Ruby 4.0**. The repo uses [mise](https://mise.jdx.dev): its
[`mise.toml`](mise.toml) pins `ruby = "4.0"` and sets `ruby.compile = false`,
so mise downloads a **precompiled** Ruby (no C compiler needed).

```bash
mise install
```

Pick the lesson by changing `CURRENT_CLASS` in [`src/main.rb`](src/main.rb):

```ruby
CURRENT_CLASS = 39
```

Then run:

```bash
ruby src/main.rb      # runs CURRENT_CLASS
ruby src/main.rb 12   # runs class 12 (the argument overrides CURRENT_CLASS)
ruby src/main.rb 0    # any number that isn't a class runs the exercises
```

Run the tests:

```bash
ruby test/lessons_test.rb    # every lesson, in order
ruby test/exercises_test.rb  # the exercises
```

> Shell not activated by mise? Prefix the commands with `mise exec --`, like
> `mise exec -- ruby src/main.rb`.
>
> Class 39 prints Ruby's `warning: Ractor API is experimental...` on purpose,
> it's not an error.

[Back to top](#learning-ruby)
