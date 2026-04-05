# frozen_string_literal: true

module JqlParser
  module Ast
    class TerminalClause < Node
      attr_reader :field, :operator, :operand, :predicates

      def initialize(field:, operator:, operand: nil, predicates: [], **rest)
        super(**rest)
        @field = field
        @operator = operator
        @operand = operand
        @predicates = predicates
      end

      def accept(visitor)
        visitor.visit_terminal_clause(self)
      end
    end
  end
end
