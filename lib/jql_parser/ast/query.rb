# frozen_string_literal: true

module JqlParser
  module Ast
    class Query < Node
      attr_reader :where_clause, :order_by

      def initialize(where_clause: nil, order_by: nil, **rest)
        super(**rest)
        @where_clause = where_clause
        @order_by = order_by
      end

      def accept(visitor)
        visitor.visit_query(self)
      end
    end
  end
end
