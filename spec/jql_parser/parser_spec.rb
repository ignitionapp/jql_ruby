# frozen_string_literal: true

RSpec.describe JqlParser::Parser do
  def parse(input)
    tokens = JqlParser::Lexer.new(input).tokenize
    parser = described_class.new(tokens)
    query = parser.parse
    [query, parser.errors]
  end

  def parse!(input)
    query, errors = parse(input)
    expect(errors).to be_empty, -> { "Parse errors: #{errors.map(&:message).join(", ")}" }
    query
  end

  describe "empty query" do
    it "parses empty input" do
      query = parse!("")
      expect(query).to be_a(JqlParser::Ast::Query)
      expect(query.where_clause).to be_nil
      expect(query.order_by).to be_nil
    end
  end

  describe "equals clause" do
    it "parses field = value" do
      query = parse!("project = TEST")
      clause = query.where_clause
      expect(clause).to be_a(JqlParser::Ast::TerminalClause)
      expect(clause.field.name).to eq("project")
      expect(clause.operator.value).to eq(:eq)
      expect(clause.operand.value).to eq("TEST")
    end

    it "parses field != value" do
      query = parse!('status != "Done"')
      clause = query.where_clause
      expect(clause.operator.value).to eq(:not_eq)
      expect(clause.operand.value).to eq("Done")
    end

    it "parses field = EMPTY" do
      query = parse!("assignee = EMPTY")
      clause = query.where_clause
      expect(clause.operand).to be_a(JqlParser::Ast::KeywordOperand)
      expect(clause.operand.value).to eq(:empty)
    end

    it "parses field = function()" do
      query = parse!("assignee = currentUser()")
      clause = query.where_clause
      expect(clause.operand).to be_a(JqlParser::Ast::FunctionOperand)
      expect(clause.operand.name).to eq("currentUser")
      expect(clause.operand.arguments).to be_empty
    end
  end

  describe "comparison clause" do
    it "parses >" do
      query = parse!("votes > 4")
      expect(query.where_clause.operator.value).to eq(:gt)
    end

    it "parses >=" do
      query = parse!("votes >= 4")
      expect(query.where_clause.operator.value).to eq(:gteq)
    end

    it "parses <" do
      query = parse!("votes < 10")
      expect(query.where_clause.operator.value).to eq(:lt)
    end

    it "parses <=" do
      query = parse!('updated <= "-4w 2d"')
      clause = query.where_clause
      expect(clause.operator.value).to eq(:lteq)
      expect(clause.operand.value).to eq("-4w 2d")
    end

    it "parses comparison with function" do
      query = parse!("duedate < now()")
      clause = query.where_clause
      expect(clause.operator.value).to eq(:lt)
      expect(clause.operand).to be_a(JqlParser::Ast::FunctionOperand)
      expect(clause.operand.name).to eq("now")
    end
  end

  describe "like clause" do
    it "parses ~" do
      query = parse!("summary ~ win")
      expect(query.where_clause.operator.value).to eq(:like)
    end

    it "parses !~" do
      query = parse!("summary !~ run")
      expect(query.where_clause.operator.value).to eq(:not_like)
    end
  end

  describe "IN clause" do
    it "parses IN with list" do
      query = parse!("reporter IN (jsmith, jbrown, jjones)")
      clause = query.where_clause
      expect(clause.operator.value).to eq(:in)
      expect(clause.operand).to be_a(JqlParser::Ast::ListOperand)
      expect(clause.operand.values.map(&:value)).to eq(%w[jsmith jbrown jjones])
    end

    it "parses NOT IN with list" do
      query = parse!("assignee NOT IN (Jack, Jill)")
      clause = query.where_clause
      expect(clause.operator.value).to eq(:not_in)
      expect(clause.operand.values.map(&:value)).to eq(%w[Jack Jill])
    end

    it "parses IN with function" do
      query = parse!("project IN projectsLeadByUser()")
      clause = query.where_clause
      expect(clause.operator.value).to eq(:in)
      expect(clause.operand).to be_a(JqlParser::Ast::FunctionOperand)
    end
  end

  describe "IS clause" do
    it "parses IS EMPTY" do
      query = parse!("fixVersion IS EMPTY")
      clause = query.where_clause
      expect(clause.operator.value).to eq(:is)
      expect(clause.operand.value).to eq(:empty)
    end

    it "parses IS NOT EMPTY" do
      query = parse!("votes IS NOT EMPTY")
      clause = query.where_clause
      expect(clause.operator.value).to eq(:is_not)
    end

    it "parses IS NULL" do
      query = parse!("fixVersion IS NULL")
      clause = query.where_clause
      expect(clause.operand.value).to eq(:null)
    end
  end

  describe "WAS clause" do
    it "parses WAS with value" do
      query = parse!('status WAS "In Progress"')
      clause = query.where_clause
      expect(clause.operator.value).to eq(:was)
      expect(clause.operand.value).to eq("In Progress")
    end

    it "parses WAS NOT" do
      query = parse!('status WAS NOT "In Progress"')
      clause = query.where_clause
      expect(clause.operator.value).to eq(:was_not)
    end

    it "parses WAS with predicates" do
      query = parse!('status WAS "Resolved" BY jsmith BEFORE "2019/02/02"')
      clause = query.where_clause
      expect(clause.predicates.length).to eq(2)
      expect(clause.predicates[0].operator).to eq(:by)
      expect(clause.predicates[0].operand.value).to eq("jsmith")
      expect(clause.predicates[1].operator).to eq(:before)
      expect(clause.predicates[1].operand.value).to eq("2019/02/02")
    end

    it "parses WAS IN" do
      query = parse!('status WAS IN ("Resolved", "In Progress")')
      clause = query.where_clause
      expect(clause.operator.value).to eq(:was_in)
      expect(clause.operand).to be_a(JqlParser::Ast::ListOperand)
    end

    it "parses WAS NOT IN" do
      query = parse!('status WAS NOT IN ("Resolved", "In Progress")')
      clause = query.where_clause
      expect(clause.operator.value).to eq(:was_not_in)
    end
  end

  describe "CHANGED clause" do
    it "parses CHANGED" do
      query = parse!("assignee CHANGED")
      clause = query.where_clause
      expect(clause.operator.value).to eq(:changed)
      expect(clause.operand).to be_nil
    end

    it "parses CHANGED with predicates" do
      query = parse!('status CHANGED FROM "In Progress" TO "Open"')
      clause = query.where_clause
      expect(clause.operator.value).to eq(:changed)
      expect(clause.predicates.length).to eq(2)
      expect(clause.predicates[0].operator).to eq(:from)
      expect(clause.predicates[0].operand.value).to eq("In Progress")
      expect(clause.predicates[1].operator).to eq(:to)
      expect(clause.predicates[1].operand.value).to eq("Open")
    end

    it "parses CHANGED with date predicates" do
      query = parse!("priority CHANGED BY freddo BEFORE endOfWeek() AFTER startOfWeek()")
      clause = query.where_clause
      expect(clause.predicates.length).to eq(3)
      expect(clause.predicates[0].operator).to eq(:by)
      expect(clause.predicates[1].operator).to eq(:before)
      expect(clause.predicates[1].operand).to be_a(JqlParser::Ast::FunctionOperand)
      expect(clause.predicates[2].operator).to eq(:after)
    end
  end

  describe "compound clauses" do
    it "parses AND" do
      query = parse!("project = A AND status = B")
      clause = query.where_clause
      expect(clause).to be_a(JqlParser::Ast::AndClause)
      expect(clause.clauses.length).to eq(2)
    end

    it "parses OR" do
      query = parse!("reporter = jsmith OR reporter = jbrown")
      clause = query.where_clause
      expect(clause).to be_a(JqlParser::Ast::OrClause)
      expect(clause.clauses.length).to eq(2)
    end

    it "gives AND higher precedence than OR" do
      query = parse!("a = 1 OR b = 2 AND c = 3")
      clause = query.where_clause
      expect(clause).to be_a(JqlParser::Ast::OrClause)
      expect(clause.clauses[0]).to be_a(JqlParser::Ast::TerminalClause)
      expect(clause.clauses[1]).to be_a(JqlParser::Ast::AndClause)
    end

    it "parses chained AND" do
      query = parse!("a = 1 AND b = 2 AND c = 3")
      clause = query.where_clause
      expect(clause).to be_a(JqlParser::Ast::AndClause)
      expect(clause.clauses.length).to eq(3)
    end
  end

  describe "NOT clause" do
    it "parses NOT keyword" do
      query = parse!("NOT assignee = jsmith")
      clause = query.where_clause
      expect(clause).to be_a(JqlParser::Ast::NotClause)
      expect(clause.operator).to eq(:not)
      expect(clause.clause).to be_a(JqlParser::Ast::TerminalClause)
    end

    it "parses ! operator" do
      query = parse!("! assignee = jsmith")
      clause = query.where_clause
      expect(clause).to be_a(JqlParser::Ast::NotClause)
      expect(clause.operator).to eq(:bang)
    end
  end

  describe "sub-clauses (parentheses)" do
    it "parses grouped clauses" do
      query = parse!("(project = A OR project = B) AND status = Open")
      clause = query.where_clause
      expect(clause).to be_a(JqlParser::Ast::AndClause)
      expect(clause.clauses[0]).to be_a(JqlParser::Ast::OrClause)
    end

    it "parses nested parentheses" do
      query = parse!("NOT (reporter = jsmith OR reporter = jbrown)")
      clause = query.where_clause
      expect(clause).to be_a(JqlParser::Ast::NotClause)
      expect(clause.clause).to be_a(JqlParser::Ast::OrClause)
    end
  end

  describe "ORDER BY" do
    it "parses ORDER BY with single field" do
      query = parse!("project = TEST ORDER BY created")
      expect(query.order_by).to be_a(JqlParser::Ast::OrderBy)
      expect(query.order_by.fields.length).to eq(1)
      expect(query.order_by.fields[0].field.name).to eq("created")
      expect(query.order_by.fields[0].direction).to be_nil
    end

    it "parses ORDER BY with direction" do
      query = parse!("project = TEST ORDER BY created DESC")
      expect(query.order_by.fields[0].direction).to eq(:desc)
    end

    it "parses ORDER BY with multiple fields" do
      query = parse!("project = TEST ORDER BY created, priority DESC")
      expect(query.order_by.fields.length).to eq(2)
      expect(query.order_by.fields[0].field.name).to eq("created")
      expect(query.order_by.fields[1].field.name).to eq("priority")
      expect(query.order_by.fields[1].direction).to eq(:desc)
    end

    it "parses ORDER BY without where clause" do
      query = parse!("ORDER BY created ASC")
      expect(query.where_clause).to be_nil
      expect(query.order_by.fields[0].direction).to eq(:asc)
    end
  end

  describe "functions" do
    it "parses function with no arguments" do
      query = parse!("assignee = currentUser()")
      operand = query.where_clause.operand
      expect(operand).to be_a(JqlParser::Ast::FunctionOperand)
      expect(operand.name).to eq("currentUser")
      expect(operand.arguments).to be_empty
    end

    it "parses function with arguments" do
      query = parse!('duedate > startOfMonth("-1")')
      operand = query.where_clause.operand
      expect(operand.name).to eq("startOfMonth")
      expect(operand.arguments.length).to eq(1)
      expect(operand.arguments[0].value).to eq("-1")
    end

    it "parses function with multiple arguments" do
      query = parse!('issue IN issueHistory(10, "test")')
      operand = query.where_clause.operand
      expect(operand.arguments.length).to eq(2)
    end
  end

  describe "custom fields" do
    it "parses cf[number]" do
      query = parse!("cf[10001] = value")
      field = query.where_clause.field
      expect(field).to be_a(JqlParser::Ast::CustomField)
      expect(field.id).to eq(10001)
    end
  end

  describe "quoted string values" do
    it "handles quoted field values" do
      query = parse!('project = "My Project"')
      expect(query.where_clause.operand.value).to eq("My Project")
    end

    it "handles single-quoted values" do
      query = parse!("project = 'My Project'")
      expect(query.where_clause.operand.value).to eq("My Project")
    end
  end
end
