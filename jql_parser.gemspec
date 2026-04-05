# frozen_string_literal: true

require_relative "lib/jql_parser/version"

Gem::Specification.new do |spec|
  spec.name = "jql_parser"
  spec.version = JqlParser::VERSION
  spec.authors = ["Ben Caldwell"]
  spec.email = ["ben@ignitionapp.com"]
  spec.summary = "A pure-Ruby parser for Jira Query Language (JQL)"
  spec.description = "Parses JQL strings into an abstract syntax tree (AST). " \
                     "Modeled after the Atlaskit @atlaskit/jql-parser grammar."
  spec.homepage = "https://github.com/ignitionapp/jql_parser"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.0"

  spec.metadata = {
    "source_code_uri" => spec.homepage,
    "changelog_uri" => "#{spec.homepage}/blob/master/CHANGELOG.md",
    "bug_tracker_uri" => "#{spec.homepage}/issues",
  }

  spec.files = Dir["lib/**/*.rb", "LICENSE", "README.md", "CHANGELOG.md"]
  spec.require_paths = ["lib"]

  spec.add_development_dependency "activerecord", ">= 7.0"
  spec.add_development_dependency "rake", "~> 13.0"
  spec.add_development_dependency "rspec", "~> 3.0"
  spec.add_development_dependency "sqlite3"
end
