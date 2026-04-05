# frozen_string_literal: true

require "active_record"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")

ActiveRecord::Schema.define do
  create_table :issues, force: true do |t|
    t.string :project_key
    t.string :status
    t.string :assignee
    t.string :summary
    t.string :priority
    t.integer :votes, default: 0
    t.datetime :created_at
    t.datetime :due_date
  end
end

class Issue < ActiveRecord::Base; end

RSpec.describe JqlParser::Adapters::ActiveRecord do
  def build_adapter(&block)
    described_class.new(Issue) do |config|
      config.field "project", column: :project_key
      config.field "status"
      config.field "assignee"
      config.field "summary"
      config.field "priority"
      config.field "votes"
      config.field "created", column: :created_at
      config.field "duedate", column: :due_date
      config.function("currentUser") { |ctx| ctx[:current_user] }
      config.function("now") { |_ctx| Time.now }
      block&.call(config)
    end
  end

  def apply_jql(jql, adapter: build_adapter, context: {})
    result = JqlParser.parse(jql)
    expect(result).to be_success, -> { "Parse errors: #{result.errors.map(&:message).join(", ")}" }
    adapter.apply(result.query, context: context)
  end

  before(:each) do
    Issue.delete_all
  end

  describe "equals operator" do
    it "filters with =" do
      Issue.create!(project_key: "FOO", status: "Open")
      Issue.create!(project_key: "BAR", status: "Open")

      scope = apply_jql("project = FOO")
      expect(scope.count).to eq(1)
      expect(scope.first.project_key).to eq("FOO")
    end

    it "filters with !=" do
      Issue.create!(project_key: "FOO", status: "Open")
      Issue.create!(project_key: "BAR", status: "Closed")

      scope = apply_jql("status != Open")
      expect(scope.count).to eq(1)
      expect(scope.first.status).to eq("Closed")
    end
  end

  describe "comparison operators" do
    before do
      Issue.create!(project_key: "A", votes: 2)
      Issue.create!(project_key: "B", votes: 5)
      Issue.create!(project_key: "C", votes: 10)
    end

    it "filters with >" do
      expect(apply_jql("votes > 5").count).to eq(1)
    end

    it "filters with >=" do
      expect(apply_jql("votes >= 5").count).to eq(2)
    end

    it "filters with <" do
      expect(apply_jql("votes < 5").count).to eq(1)
    end

    it "filters with <=" do
      expect(apply_jql("votes <= 5").count).to eq(2)
    end
  end

  describe "LIKE operator" do
    before do
      Issue.create!(summary: "Fix the login bug", project_key: "A")
      Issue.create!(summary: "Add new feature", project_key: "B")
      Issue.create!(summary: "Login page redesign", project_key: "C")
    end

    it "filters with ~ (contains)" do
      scope = apply_jql("summary ~ login")
      expect(scope.count).to eq(2)
    end

    it "filters with !~ (does not contain)" do
      scope = apply_jql("summary !~ login")
      expect(scope.count).to eq(1)
      expect(scope.first.summary).to eq("Add new feature")
    end

    it "escapes SQL LIKE wildcards in user input" do
      Issue.create!(summary: "100% complete", project_key: "D")
      Issue.create!(summary: "100 percent", project_key: "E")

      scope = apply_jql('summary ~ "100%"')
      expect(scope.count).to eq(1)
      expect(scope.first.summary).to eq("100% complete")
    end

    it "escapes underscore wildcards in user input" do
      Issue.create!(summary: "test_case", project_key: "F")
      Issue.create!(summary: "testXcase", project_key: "G")

      scope = apply_jql('summary ~ "test_case"')
      expect(scope.count).to eq(1)
      expect(scope.first.summary).to eq("test_case")
    end
  end

  describe "IN operator" do
    before do
      Issue.create!(status: "Open", project_key: "A")
      Issue.create!(status: "Closed", project_key: "B")
      Issue.create!(status: "In Progress", project_key: "C")
    end

    it "filters with IN" do
      scope = apply_jql('status IN (Open, Closed)')
      expect(scope.count).to eq(2)
    end

    it "filters with NOT IN" do
      scope = apply_jql("status NOT IN (Open, Closed)")
      expect(scope.count).to eq(1)
      expect(scope.first.status).to eq("In Progress")
    end
  end

  describe "IS operator" do
    before do
      Issue.create!(assignee: "jsmith", project_key: "A")
      Issue.create!(assignee: nil, project_key: "B")
    end

    it "filters with IS EMPTY" do
      scope = apply_jql("assignee IS EMPTY")
      expect(scope.count).to eq(1)
      expect(scope.first.assignee).to be_nil
    end

    it "filters with IS NOT EMPTY" do
      scope = apply_jql("assignee IS NOT EMPTY")
      expect(scope.count).to eq(1)
      expect(scope.first.assignee).to eq("jsmith")
    end
  end

  describe "AND / OR / NOT" do
    before do
      Issue.create!(project_key: "FOO", status: "Open")
      Issue.create!(project_key: "FOO", status: "Closed")
      Issue.create!(project_key: "BAR", status: "Open")
    end

    it "combines with AND" do
      scope = apply_jql("project = FOO AND status = Open")
      expect(scope.count).to eq(1)
    end

    it "combines with OR" do
      scope = apply_jql("project = FOO OR status = Open")
      expect(scope.count).to eq(3)
    end

    it "negates with NOT" do
      scope = apply_jql("NOT status = Open")
      expect(scope.count).to eq(1)
      expect(scope.first.status).to eq("Closed")
    end

    it "handles grouped OR within AND" do
      scope = apply_jql("(project = FOO OR project = BAR) AND status = Open")
      expect(scope.count).to eq(2)
    end
  end

  describe "ORDER BY" do
    before do
      Issue.create!(project_key: "A", votes: 10, created_at: 2.days.ago)
      Issue.create!(project_key: "B", votes: 5, created_at: 1.day.ago)
      Issue.create!(project_key: "C", votes: 20, created_at: Time.now)
    end

    it "orders by a single field ascending" do
      scope = apply_jql("project = A OR project = B OR project = C ORDER BY votes ASC")
      expect(scope.map(&:votes)).to eq([5, 10, 20])
    end

    it "orders by a single field descending" do
      scope = apply_jql("project = A OR project = B OR project = C ORDER BY votes DESC")
      expect(scope.map(&:votes)).to eq([20, 10, 5])
    end

    it "orders by multiple fields" do
      Issue.create!(project_key: "D", votes: 5, created_at: 3.days.ago)
      scope = apply_jql("votes >= 0 ORDER BY votes ASC, created DESC")
      projects = scope.map(&:project_key)
      expect(projects.first(2)).to eq(%w[B D])
    end
  end

  describe "functions" do
    it "resolves function operands via context" do
      Issue.create!(assignee: "ben", project_key: "A")
      Issue.create!(assignee: "other", project_key: "B")

      scope = apply_jql("assignee = currentUser()", context: { current_user: "ben" })
      expect(scope.count).to eq(1)
      expect(scope.first.assignee).to eq("ben")
    end
  end

  describe "custom field resolvers" do
    it "delegates to the block for custom fields" do
      Issue.create!(project_key: "A", status: "Open", priority: "High")
      Issue.create!(project_key: "B", status: "Closed", priority: "Low")

      adapter = described_class.new(Issue) do |config|
        config.field "priority" do |scope, operator, value|
          case operator
          when :eq
            scope.where(priority: value)
          when :not_eq
            scope.where.not(priority: value)
          else
            raise "unsupported"
          end
        end
      end

      scope = apply_jql("priority = High", adapter: adapter)
      expect(scope.count).to eq(1)
      expect(scope.first.priority).to eq("High")
    end

    it "passes predicates to 4-arity custom resolvers" do
      Issue.create!(project_key: "A", status: "Open")
      received_predicates = nil

      adapter = described_class.new(Issue) do |config|
        config.field "status" do |scope, operator, value, predicates|
          received_predicates = predicates
          scope.where(status: value)
        end
      end

      apply_jql('status WAS "Open" BY jsmith AFTER "2020/01/01"', adapter: adapter)
      expect(received_predicates).to eq([
        { operator: :by, operand: "jsmith" },
        { operator: :after, operand: "2020/01/01" },
      ])
    end

    it "works with 3-arity custom resolvers that do not accept predicates" do
      Issue.create!(project_key: "A", status: "Open")

      adapter = described_class.new(Issue) do |config|
        config.field "status" do |scope, _operator, value|
          scope.where(status: value)
        end
      end

      scope = apply_jql("status = Open", adapter: adapter)
      expect(scope.count).to eq(1)
    end
  end

  describe "error handling" do
    it "raises UnknownFieldError for unmapped fields" do
      expect {
        apply_jql("unknown_field = value")
      }.to raise_error(JqlParser::UnknownFieldError, /unknown_field/)
    end

    it "raises UnknownFunctionError for unmapped functions" do
      expect {
        apply_jql("status = unknownFunc()")
      }.to raise_error(JqlParser::UnknownFunctionError, /unknownFunc/)
    end

    it "raises UnsupportedOperatorError for WAS without custom resolver" do
      expect {
        apply_jql('status WAS "Open"')
      }.to raise_error(JqlParser::UnsupportedOperatorError, /was/)
    end

    it "raises UnsupportedOperatorError for CHANGED without custom resolver" do
      expect {
        apply_jql("status CHANGED")
      }.to raise_error(JqlParser::UnsupportedOperatorError, /changed/)
    end
  end
end
