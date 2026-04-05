# frozen_string_literal: true

module JqlParser
  class Result
    attr_reader :query, :errors

    def initialize(query:, errors: [])
      @query = query
      @errors = errors
    end

    def success?
      @errors.empty?
    end
  end
end
