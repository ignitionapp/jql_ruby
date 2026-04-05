# frozen_string_literal: true

require_relative "jql_parser/version"
require_relative "jql_parser/errors"
require_relative "jql_parser/token"
require_relative "jql_parser/lexer"
require_relative "jql_parser/ast"
require_relative "jql_parser/parser"
require_relative "jql_parser/result"
require_relative "jql_parser/adapters"

module JqlParser
  def self.parse(input)
    tokens = Lexer.new(input).tokenize
    parser = Parser.new(tokens)
    query = parser.parse
    Result.new(query: query, errors: parser.errors)
  end
end
