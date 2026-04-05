# frozen_string_literal: true

module JqlParser
  module Adapters
    class ActiveRecord < Base
      protected

      def build_scope(model)
        model.all
      end

      def apply_and(_scope, scopes)
        scopes.reduce(:merge)
      end

      def apply_or(_scope, scopes)
        scopes.reduce(:or)
      end

      def apply_not(scope, inner_scope)
        scope.where(inner_scope.where_clause.ast.not)
      end

      def apply_terminal(scope, field_def, operator, value)
        column = arel_column(field_def)

        predicate = case operator
        when :eq
          column.eq(value)
        when :not_eq
          column.not_eq(value)
        when :lt
          column.lt(value)
        when :gt
          column.gt(value)
        when :lteq
          column.lteq(value)
        when :gteq
          column.gteq(value)
        when :like
          column.matches("%#{sanitize_like(value)}%", "\\", true)
        when :not_like
          column.does_not_match("%#{sanitize_like(value)}%", "\\", true)
        when :in
          column.in(value)
        when :not_in
          column.not_in(value)
        when :is
          column.eq(nil)
        when :is_not
          column.not_eq(nil)
        else
          raise UnsupportedOperatorError, "unsupported operator: #{operator.inspect}"
        end

        scope.where(predicate)
      end

      def apply_order(scope, field_def, direction)
        column = arel_column(field_def)
        scope.order(column.send(direction))
      end

      private

      def arel_column(field_def)
        model.arel_table[field_def.column]
      end

      def sanitize_like(value)
        value.to_s.gsub("\\", "\\\\\\\\").gsub("%", "\\%").gsub("_", "\\_")
      end
    end
  end
end
