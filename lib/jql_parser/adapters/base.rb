# frozen_string_literal: true

module JqlParser
  module Adapters
    class Base
      attr_reader :model, :config

      def initialize(model, &block)
        @model = model
        @config = Configuration.new
        block&.call(@config)
      end

      def apply(query, context: {})
        scope = build_scope(model)
        scope = visit_where(scope, query.where_clause, context) if query.where_clause
        scope = visit_order_by(scope, query.order_by, context) if query.order_by
        scope
      end

      protected

      # subclasses must override these hooks

      def build_scope(_model)
        raise NotImplementedError
      end

      def apply_and(_scope, _scopes)
        raise NotImplementedError
      end

      def apply_or(_scope, _scopes)
        raise NotImplementedError
      end

      def apply_not(_scope, _inner_scope)
        raise NotImplementedError
      end

      def apply_terminal(_scope, _field_def, _operator, _value)
        raise NotImplementedError
      end

      def apply_order(_scope, _field_def, _direction)
        raise NotImplementedError
      end

      private

      def visit_where(scope, node, context)
        case node
        when Ast::OrClause
          visit_or(scope, node, context)
        when Ast::AndClause
          visit_and(scope, node, context)
        when Ast::NotClause
          visit_not(scope, node, context)
        when Ast::TerminalClause
          visit_terminal(scope, node, context)
        else
          raise AdapterError, "unexpected AST node: #{node.class}"
        end
      end

      def visit_or(scope, node, context)
        scopes = node.clauses.map { |clause| visit_where(build_scope(model), clause, context) }
        apply_or(scope, scopes)
      end

      def visit_and(scope, node, context)
        scopes = node.clauses.map { |clause| visit_where(build_scope(model), clause, context) }
        apply_and(scope, scopes)
      end

      def visit_not(scope, node, context)
        inner = visit_where(build_scope(model), node.clause, context)
        apply_not(scope, inner)
      end

      def visit_terminal(scope, node, context)
        field_name = resolve_field_name(node.field)
        field_def = config.resolve_field(field_name)
        operator = node.operator.value
        value = resolve_operand(node.operand, context)
        predicates = resolve_predicates(node.predicates, context)

        if field_def.custom?
          if field_def.resolver.arity == 4 || field_def.resolver.arity < 0
            field_def.resolver.call(scope, operator, value, predicates)
          else
            field_def.resolver.call(scope, operator, value)
          end
        else
          validate_operator!(operator)
          apply_terminal(scope, field_def, operator, value)
        end
      end

      def visit_order_by(scope, node, _context)
        node.fields.each do |sort|
          field_name = resolve_field_name(sort.field)
          field_def = config.resolve_field(field_name)
          direction = sort.direction || :asc
          scope = apply_order(scope, field_def, direction)
        end
        scope
      end

      def resolve_field_name(field)
        case field
        when Ast::Field
          field.name
        when Ast::CustomField
          "cf[#{field.id}]"
        else
          raise AdapterError, "unexpected field type: #{field.class}"
        end
      end

      def resolve_operand(operand, context)
        case operand
        when nil
          nil
        when Ast::ValueOperand
          operand.value
        when Ast::KeywordOperand
          nil
        when Ast::FunctionOperand
          config.resolve_function(operand.name, context)
        when Ast::ListOperand
          operand.values.map { |v| resolve_operand(v, context) }
        else
          raise AdapterError, "unexpected operand type: #{operand.class}"
        end
      end

      def resolve_predicates(predicates, context)
        predicates.map do |pred|
          { operator: pred.operator, operand: resolve_operand(pred.operand, context) }
        end
      end

      UNSUPPORTED_OPERATORS = %i[was was_not was_in was_not_in changed].freeze

      def validate_operator!(operator)
        if UNSUPPORTED_OPERATORS.include?(operator)
          raise UnsupportedOperatorError,
            "operator #{operator.inspect} requires a custom field resolver (use a block)"
        end
      end
    end
  end
end
