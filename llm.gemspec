# frozen_string_literal: true

require "./lib/llm/version"

Gem::Specification.new do |spec|
  spec.name = "llm.rb"
  spec.version = LLM::VERSION
  spec.authors = ["AL Global",
                  "Abhishek Acharya",
                  "Anand Biju",
                  "Antar Azri",
                  "Azmi Muwahid",
                  "Badri Vishal Pandey",
                  "George Pickett",
                  "Joseph Perla",
                  "Madhavi Dayma",
                  "Mika Mikasuki",
                  "Nikulin Nikita",
                  "Robert Gleeson",
                  "Rodrigo Serrano",
                  "Rohan Sharma",
                  "Runbo Li",
                  "S;Co",
                  "Samad Mahmood",
                  "Shahada",
                  "Tuan Nguyen",
                  "Vamsi-2581",
                  "erSpell",
                  "jihtsan",
                  "joo00der",
                  "pdonohoe02",
                  "pttydou",
                  "w3lld1"].sort
  spec.email = ["robert@r.uby.dev"]

  spec.summary = "A powerful AI runtime that requires nothing more     "  \
                 "than Ruby's standard library by default. It can be   "  \
                 "extended with optional dependencies that includes    "  \
                 "ActiveRecord, Sequel and 'curses' (console support). "  \
                 "Also supports concurrent AND parallel tool execution "  \
                 "(via Ractor and Kernel.fork). Concurrent execution   "  \
                 "provided by Fiber, Thread, and async gem (optional). "  \
                 "Ruby-first rather than Rails-first."

  spec.description = spec.summary

  spec.license = "MIT"
  spec.required_ruby_version = ">= 4.0.0"

  spec.homepage = "https://r.uby.dev"
  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/r-uby-dev/llm"
  spec.metadata["documentation_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "https://github.com/r-uby-dev/llm/blob/main/CHANGELOG.md"

  spec.files = Dir[
    "README.md",
    "LICENSE",
    "libexec/*",
    "lib/**/*.rb",
    "data/*.json",
    "CHANGELOG.md",
    "llm.gemspec",
    "bin/llm.rb"
  ]
  spec.executables = ["llm.rb"]
  spec.require_paths = ["lib"]

  ##
  # Nothing outside Ruby's standard library
  spec.add_runtime_dependency "net-http", "~> 0.10"
  spec.add_runtime_dependency "json", "~> 3.1"
  spec.add_runtime_dependency "securerandom", "~> 0.4"
  spec.add_runtime_dependency "time", "~> 0.5"
  spec.add_runtime_dependency "stringio", "~> 3.2"

  ##
  # Optional dependencies
  spec.add_development_dependency "webmock", "~> 3.24.0"
  spec.add_development_dependency "yard", "~> 0.9.37"
  spec.add_development_dependency "redcarpet", "~> 3.6"
  spec.add_development_dependency "webrick", "~> 1.8"
  spec.add_development_dependency "rake", "~> 13.0"
  spec.add_development_dependency "rspec", "~> 3.0"
  spec.add_development_dependency "vcr", "~> 6.0"
  spec.add_development_dependency "dotenv", "~> 2.8"
  spec.add_development_dependency "net-http-persistent", "~> 4.0"
  spec.add_development_dependency "opentelemetry-sdk", "~> 1.10"
  spec.add_development_dependency "logger", "~> 1.7"
  spec.add_development_dependency "activerecord", "~> 8.1"
  spec.add_development_dependency "sequel", "~> 5.105"
  spec.add_development_dependency "sqlite3", "~> 2.0"
  spec.add_development_dependency "xchan.rb", "~> 0.24"
  spec.add_development_dependency "pg", "~> 1.5"
  spec.add_development_dependency "irb", "~> 1.18"
  spec.add_development_dependency "async", "~> 2.45"
  spec.add_development_dependency "digest", "~> 3.3"
  spec.add_development_dependency "openssl", "~> 4.0"
end
