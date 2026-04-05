# frozen_string_literal: true

module JqlParser
  module Ast
    class OrClause < Node
      attr_reader :clauses

      def initialize(clauses:, **rest)
        super(**rest)
        @clauses = clauses
      end

      def accept(visitor)
        visitor.visit_or_clause(self)
      end
    end

    class AndClause < Node
      attr_reader :clauses

      def initialize(clauses:, **rest)
        super(**rest)
        @clauses = clauses
      end

      def accept(visitor)
        visitor.visit_and_clause(self)
      end
    end
  end
end
