# frozen_string_literal: true

require_relative "jql_ruby/version"
require_relative "jql_ruby/errors"
require_relative "jql_ruby/token"
require_relative "jql_ruby/lexer"
require_relative "jql_ruby/ast"
require_relative "jql_ruby/parser"
require_relative "jql_ruby/result"
require_relative "jql_ruby/adapters"

module JqlRuby
  def self.parse(input)
    tokens = Lexer.new(input).tokenize
    parser = Parser.new(tokens)
    query = parser.parse
    Result.new(query: query, errors: parser.errors)
  end
end
