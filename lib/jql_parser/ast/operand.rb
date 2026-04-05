# frozen_string_literal: true

module JqlParser
  module Ast
    class ValueOperand < Node
      attr_reader :value

      def initialize(value:, **rest)
        super(**rest)
        @value = value
      end

      def accept(visitor)
        visitor.visit_value_operand(self)
      end
    end

    class FunctionOperand < Node
      attr_reader :name, :arguments

      def initialize(name:, arguments: [], **rest)
        super(**rest)
        @name = name
        @arguments = arguments
      end

      def accept(visitor)
        visitor.visit_function_operand(self)
      end
    end

    class ListOperand < Node
      attr_reader :values

      def initialize(values:, **rest)
        super(**rest)
        @values = values
      end

      def accept(visitor)
        visitor.visit_list_operand(self)
      end
    end

    class KeywordOperand < Node
      attr_reader :value

      def initialize(value:, **rest)
        super(**rest)
        @value = value
      end

      def accept(visitor)
        visitor.visit_keyword_operand(self)
      end
    end
  end
end
