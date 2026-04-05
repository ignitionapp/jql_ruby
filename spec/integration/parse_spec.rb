# frozen_string_literal: true

RSpec.describe "JqlParser.parse integration" do
  def parse!(input)
    result = JqlParser.parse(input)
    expect(result).to be_success, -> { "Parse errors for '#{input}': #{result.errors.map(&:message).join(", ")}" }
    result
  end

  describe "real-world JQL queries" do
    it "parses simple equality" do
      result = parse!("project = MYPROJ")
      expect(result.query.where_clause.field.name).to eq("project")
    end

    it "parses complex AND/OR query" do
      result = parse!('project = JRA AND (status = Open OR status = "In Progress") AND assignee = currentUser()')
      query = result.query
      clause = query.where_clause
      expect(clause).to be_a(JqlParser::Ast::AndClause)
      expect(clause.clauses.length).to eq(3)
      expect(clause.clauses[1]).to be_a(JqlParser::Ast::OrClause)
      expect(clause.clauses[2].operand).to be_a(JqlParser::Ast::FunctionOperand)
    end

    it "parses query with ORDER BY" do
      result = parse!('project = MYPROJ AND status = Open ORDER BY created DESC, priority ASC')
      expect(result.query.where_clause).to be_a(JqlParser::Ast::AndClause)
      expect(result.query.order_by.fields.length).to eq(2)
      expect(result.query.order_by.fields[0].direction).to eq(:desc)
      expect(result.query.order_by.fields[1].direction).to eq(:asc)
    end

    it "parses IN clause with quoted values" do
      result = parse!('status IN ("To Do", "In Progress", "Done")')
      clause = result.query.where_clause
      expect(clause.operand.values.map(&:value)).to eq(["To Do", "In Progress", "Done"])
    end

    it "parses NOT IN clause" do
      result = parse!("assignee NOT IN (Jack, Jill, John) OR assignee IS EMPTY")
      clause = result.query.where_clause
      expect(clause).to be_a(JqlParser::Ast::OrClause)
      expect(clause.clauses[0].operator.value).to eq(:not_in)
      expect(clause.clauses[1].operator.value).to eq(:is)
    end

    it "parses date comparison with function" do
      result = parse!("duedate < now() AND resolution IS EMPTY")
      clause = result.query.where_clause
      expect(clause).to be_a(JqlParser::Ast::AndClause)
      expect(clause.clauses[0].operand).to be_a(JqlParser::Ast::FunctionOperand)
      expect(clause.clauses[1].operand.value).to eq(:empty)
    end

    it "parses WAS with multiple predicates" do
      result = parse!('status WAS "Resolved" BY jsmith DURING ("2010/01/01", "2011/01/01")')
      clause = result.query.where_clause
      expect(clause.operator.value).to eq(:was)
      expect(clause.predicates[0].operator).to eq(:by)
      expect(clause.predicates[1].operator).to eq(:during)
      expect(clause.predicates[1].operand).to be_a(JqlParser::Ast::ListOperand)
    end

    it "parses CHANGED with FROM/TO predicates" do
      result = parse!('status CHANGED FROM "In Progress" TO "Open"')
      clause = result.query.where_clause
      expect(clause.operator.value).to eq(:changed)
      expect(clause.predicates.length).to eq(2)
    end

    it "parses text search with ~" do
      result = parse!('summary ~ "full screen"')
      clause = result.query.where_clause
      expect(clause.operator.value).to eq(:like)
      expect(clause.operand.value).to eq("full screen")
    end

    it "parses NOT with parenthesized compound clause" do
      result = parse!("NOT (reporter = jsmith OR reporter = jbrown)")
      clause = result.query.where_clause
      expect(clause).to be_a(JqlParser::Ast::NotClause)
      expect(clause.clause).to be_a(JqlParser::Ast::OrClause)
    end

    it "parses relative date values" do
      result = parse!('created >= "-5d"')
      clause = result.query.where_clause
      expect(clause.operator.value).to eq(:gteq)
      expect(clause.operand.value).to eq("-5d")
    end

    it "parses version comparison" do
      result = parse!('affectedVersion IN ("3.14", "4.2")')
      clause = result.query.where_clause
      expect(clause.operand.values.map(&:value)).to eq(["3.14", "4.2"])
    end

    it "parses WAS IN with predicates" do
      result = parse!('status WAS IN ("Resolved", "In Progress")')
      clause = result.query.where_clause
      expect(clause.operator.value).to eq(:was_in)
    end

    it "parses WAS NOT IN" do
      result = parse!('status WAS NOT IN ("Resolved", "In Progress") BEFORE "2011/02/02"')
      clause = result.query.where_clause
      expect(clause.operator.value).to eq(:was_not_in)
      expect(clause.predicates.length).to eq(1)
      expect(clause.predicates[0].operator).to eq(:before)
    end

    it "parses only ORDER BY" do
      result = parse!("ORDER BY created DESC")
      expect(result.query.where_clause).to be_nil
      expect(result.query.order_by).to be_a(JqlParser::Ast::OrderBy)
    end

    it "parses empty string" do
      result = parse!("")
      expect(result.query.where_clause).to be_nil
      expect(result.query.order_by).to be_nil
    end

    it "parses reporter and assignee conditions" do
      result = parse!("reporter = currentUser() AND assignee != currentUser()")
      clause = result.query.where_clause
      expect(clause).to be_a(JqlParser::Ast::AndClause)
      expect(clause.clauses[0].operand.name).to eq("currentUser")
      expect(clause.clauses[1].operator.value).to eq(:not_eq)
    end

    it "parses custom field" do
      result = parse!("cf[10001] = value")
      field = result.query.where_clause.field
      expect(field).to be_a(JqlParser::Ast::CustomField)
      expect(field.id).to eq(10001)
    end

    it "parses IS NOT NULL" do
      result = parse!("assignee IS NOT NULL")
      clause = result.query.where_clause
      expect(clause.operator.value).to eq(:is_not)
      expect(clause.operand.value).to eq(:null)
    end

    it "parses CHANGED with BY and date predicates" do
      result = parse!("priority CHANGED BY freddo BEFORE endOfWeek() AFTER startOfWeek()")
      clause = result.query.where_clause
      expect(clause.predicates.length).to eq(3)
      expect(clause.predicates.map(&:operator)).to eq(%i[by before after])
    end
  end

  describe "error handling" do
    it "reports errors for invalid queries" do
      result = JqlParser.parse("= value")
      expect(result).not_to be_success
    end

    it "provides position information in errors" do
      result = JqlParser.parse("project = ")
      expect(result).not_to be_success
      expect(result.errors.first.position).to be_a(Integer)
    end
  end
end
