# frozen_string_literal: true

# The Ruby version of learning-rust's src/modules/path/to/module/mod.rs:
# a deeply nested namespace, Path::To::Deep. (Not `Module`: that name is
# Ruby's own Module class, so shadowing it would be confusing.)
module Path
  def self.module_path = "Module path!!"

  module To
    def self.path_to = "Path to!!"

    module Deep
      # Rust needs `super::path_to()`; Ruby finds `To` through the lexical
      # scope, because we are written inside `module To`.
      def self.call = "Path to module!! (#{To.path_to})"
    end
  end
end
