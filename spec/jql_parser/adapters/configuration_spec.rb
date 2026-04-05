# frozen_string_literal: true

RSpec.describe JqlParser::Adapters::Configuration do
  subject(:config) { described_class.new }

  describe "#field" do
    it "registers a field with default column" do
      config.field "status"
      field_def = config.resolve_field("status")
      expect(field_def.name).to eq("status")
      expect(field_def.column).to eq(:status)
      expect(field_def).not_to be_custom
    end

    it "registers a field with explicit column mapping" do
      config.field "project", column: :project_key
      field_def = config.resolve_field("project")
      expect(field_def.column).to eq(:project_key)
    end

    it "registers a field with a custom resolver block" do
      config.field("assignee") { |scope, _op, _val| scope }
      field_def = config.resolve_field("assignee")
      expect(field_def).to be_custom
    end

    it "is case-insensitive" do
      config.field "Status"
      expect(config.resolve_field("status")).to eq(config.resolve_field("STATUS"))
    end
  end

  describe "#resolve_field" do
    it "raises UnknownFieldError for unregistered fields" do
      expect { config.resolve_field("nonexistent") }.to raise_error(
        JqlParser::UnknownFieldError, /nonexistent/
      )
    end
  end

  describe "#function" do
    it "registers and resolves a function" do
      config.function("now") { |_ctx| "2026-04-05" }
      result = config.resolve_function("now", {})
      expect(result).to eq("2026-04-05")
    end

    it "passes context to the function resolver" do
      config.function("currentUser") { |ctx| ctx[:user] }
      result = config.resolve_function("currentUser", { user: "jsmith" })
      expect(result).to eq("jsmith")
    end

    it "is case-insensitive" do
      config.function("currentUser") { |_ctx| "ben" }
      expect(config.resolve_function("CURRENTUSER", {})).to eq("ben")
    end
  end

  describe "#resolve_function" do
    it "raises UnknownFunctionError for unregistered functions" do
      expect { config.resolve_function("nope", {}) }.to raise_error(
        JqlParser::UnknownFunctionError, /nope/
      )
    end
  end
end
