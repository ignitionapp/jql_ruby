# frozen_string_literal: true

module JqlParser
  module Ast
    class Field < Node
      attr_reader :name, :properties

      def initialize(name:, properties: [], **rest)
        super(**rest)
        @name = name
        @properties = properties
      end

      def accept(visitor)
        visitor.visit_field(self)
      end
    end

    class CustomField < Node
      attr_reader :id, :properties

      def initialize(id:, properties: [], **rest)
        super(**rest)
        @id = id
        @properties = properties
      end

      def accept(visitor)
        visitor.visit_custom_field(self)
      end
    end

    class FieldProperty < Node
      attr_reader :keys, :argument

      def initialize(keys:, argument: nil, **rest)
        super(**rest)
        @keys = keys
        @argument = argument
      end

      def accept(visitor)
        visitor.visit_field_property(self)
      end
    end
  end
end
