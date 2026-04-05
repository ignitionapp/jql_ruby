# frozen_string_literal: true

module JqlParser
  module Adapters
    FieldDefinition = Struct.new(:name, :column, :resolver, keyword_init: true) do
      def custom?
        !resolver.nil?
      end
    end

    class Configuration
      attr_reader :field_definitions, :function_resolvers

      def initialize
        @field_definitions = {}
        @function_resolvers = {}
      end

      def field(name, column: nil, &block)
        normalized = name.to_s.downcase
        col = column || name.to_sym
        @field_definitions[normalized] = FieldDefinition.new(
          name: normalized,
          column: col,
          resolver: block
        )
      end

      def function(name, &block)
        normalized = name.to_s.downcase
        @function_resolvers[normalized] = block
      end

      def resolve_field(name)
        normalized = name.to_s.downcase
        @field_definitions.fetch(normalized) do
          raise UnknownFieldError, "unknown JQL field: #{name.inspect}"
        end
      end

      def resolve_function(name, context)
        normalized = name.to_s.downcase
        resolver = @function_resolvers.fetch(normalized) do
          raise UnknownFunctionError, "unknown JQL function: #{name.inspect}"
        end
        resolver.call(context)
      end
    end
  end
end
