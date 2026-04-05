# frozen_string_literal: true

module JqlParser
  module Ast
    class OrderBy < Node
      attr_reader :fields

      def initialize(fields:, **rest)
        super(**rest)
        @fields = fields
      end

      def accept(visitor)
        visitor.visit_order_by(self)
      end
    end

    class SearchSort < Node
      attr_reader :field, :direction

      def initialize(field:, direction: nil, **rest)
        super(**rest)
        @field = field
        @direction = direction
      end

      def accept(visitor)
        visitor.visit_search_sort(self)
      end
    end
  end
end
