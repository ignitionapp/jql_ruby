# frozen_string_literal: true

module JqlParser
  module Ast
    class NotClause < Node
      attr_reader :clause, :operator

      def initialize(clause:, operator: :not, **rest)
        super(**rest)
        @clause = clause
        @operator = operator
      end

      def accept(visitor)
        visitor.visit_not_clause(self)
      end
    end
  end
end
