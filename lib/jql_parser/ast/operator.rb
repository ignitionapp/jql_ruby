# frozen_string_literal: true

module JqlParser
  module Ast
    class Operator < Node
      attr_reader :value

      TYPES = %i[
        eq not_eq
        lt gt lteq gteq
        like not_like
        in not_in
        is is_not
        was was_not was_in was_not_in
        changed
      ].freeze

      def initialize(value:, **rest)
        super(**rest)
        @value = value
      end

      def accept(visitor)
        visitor.visit_operator(self)
      end
    end
  end
end
