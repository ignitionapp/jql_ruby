# frozen_string_literal: true

module JqlParser
  module Ast
    class Predicate < Node
      attr_reader :operator, :operand

      OPERATORS = %i[after before during on by from to].freeze

      def initialize(operator:, operand:, **rest)
        super(**rest)
        @operator = operator
        @operand = operand
      end

      def accept(visitor)
        visitor.visit_predicate(self)
      end
    end
  end
end
