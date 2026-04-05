# frozen_string_literal: true

module JqlParser
  module Ast
    class Node
      attr_reader :position

      def initialize(position: nil)
        @position = position
      end

      def accept(visitor)
        raise NotImplementedError
      end

      def ==(other)
        other.is_a?(self.class) && instance_variables.all? do |ivar|
          instance_variable_get(ivar) == other.instance_variable_get(ivar)
        end
      end

      alias_method :eql?, :==
    end
  end
end
