# frozen_string_literal: true

module JqlParser
  class Error < StandardError; end

  class ParseError < Error
    attr_reader :position, :line, :column

    def initialize(message, position: nil, line: nil, column: nil)
      @position = position
      @line = line
      @column = column

      parts = [message]
      parts << "at position #{position}" if position
      super(parts.join(" "))
    end
  end

  class LexerError < ParseError; end

  class AdapterError < Error; end
  class UnknownFieldError < AdapterError; end
  class UnknownFunctionError < AdapterError; end
  class UnsupportedOperatorError < AdapterError; end
end
