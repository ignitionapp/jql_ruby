# frozen_string_literal: true

RSpec.describe JqlParser::Lexer do
  def tokenize(input)
    described_class.new(input).tokenize
  end

  def token_types(input)
    tokenize(input).map(&:type)
  end

  def token_values(input)
    tokenize(input).map(&:value)
  end

  describe "delimiters" do
    it "tokenizes parentheses" do
      expect(token_types("()")).to eq(%i[lparen rparen eof])
    end

    it "tokenizes brackets" do
      expect(token_types("[]")).to eq(%i[lbracket rbracket eof])
    end

    it "tokenizes comma" do
      expect(token_types(",")).to eq(%i[comma eof])
    end

    it "tokenizes dot" do
      expect(token_types(".")).to eq(%i[dot eof])
    end
  end

  describe "operators" do
    it "tokenizes =" do
      expect(token_types("=")).to eq(%i[equals eof])
    end

    it "tokenizes !=" do
      expect(token_types("!=")).to eq(%i[not_equals eof])
    end

    it "tokenizes <" do
      expect(token_types("<")).to eq(%i[lt eof])
    end

    it "tokenizes >" do
      expect(token_types(">")).to eq(%i[gt eof])
    end

    it "tokenizes <=" do
      expect(token_types("<=")).to eq(%i[lteq eof])
    end

    it "tokenizes >=" do
      expect(token_types(">=")).to eq(%i[gteq eof])
    end

    it "tokenizes ~" do
      expect(token_types("~")).to eq(%i[like eof])
    end

    it "tokenizes !~" do
      expect(token_types("!~")).to eq(%i[not_like eof])
    end

    it "tokenizes standalone !" do
      expect(token_types("!")).to eq(%i[bang eof])
    end
  end

  describe "keywords" do
    %w[AND OR NOT IN IS WAS CHANGED ORDER BY ASC DESC EMPTY NULL AFTER BEFORE DURING ON FROM TO].each do |kw|
      it "recognizes #{kw} (case-insensitive)" do
        tokens = tokenize(kw.downcase)
        expect(tokens.first.type).to eq(kw.downcase.to_sym)

        tokens = tokenize(kw.upcase)
        expect(tokens.first.type).to eq(kw.downcase.to_sym)

        tokens = tokenize(kw.capitalize)
        expect(tokens.first.type).to eq(kw.downcase.to_sym)
      end
    end
  end

  describe "strings" do
    it "tokenizes unquoted strings" do
      tokens = tokenize("project")
      expect(tokens.first).to have_attributes(type: :string, value: "project")
    end

    it "tokenizes double-quoted strings" do
      tokens = tokenize('"hello world"')
      expect(tokens.first).to have_attributes(type: :quoted_string, value: "hello world")
    end

    it "tokenizes single-quoted strings" do
      tokens = tokenize("'hello world'")
      expect(tokens.first).to have_attributes(type: :quoted_string, value: "hello world")
    end

    it "handles escape sequences in quoted strings" do
      tokens = tokenize('"hello\\"world"')
      expect(tokens.first.value).to eq('hello"world')
    end

    it "handles backslash escapes" do
      tokens = tokenize('"hello\\\\world"')
      expect(tokens.first.value).to eq("hello\\world")
    end

    it "raises on unterminated strings" do
      expect { tokenize('"unterminated') }.to raise_error(JqlParser::LexerError, /unterminated/)
    end

    it "preserves original value for unquoted strings that look like keywords elsewhere" do
      tokens = tokenize("myField")
      expect(tokens.first.value).to eq("myField")
    end
  end

  describe "numbers" do
    it "tokenizes positive integers" do
      tokens = tokenize("42")
      expect(tokens.first).to have_attributes(type: :number, value: "42")
    end

    it "tokenizes negative numbers" do
      tokens = tokenize("-5")
      expect(tokens.first).to have_attributes(type: :number, value: "-5")
    end

    it "tokenizes decimals" do
      tokens = tokenize("3.14")
      expect(tokens.first).to have_attributes(type: :number, value: "3.14")
    end
  end

  describe "whitespace handling" do
    it "skips whitespace between tokens" do
      types = token_types("project  =   TEST")
      expect(types).to eq(%i[string equals string eof])
    end

    it "skips tabs and newlines" do
      types = token_types("project\t=\nTEST")
      expect(types).to eq(%i[string equals string eof])
    end
  end

  describe "position tracking" do
    it "records token positions" do
      tokens = tokenize("project = TEST")
      expect(tokens[0].position).to eq(0)
      expect(tokens[1].position).to eq(8)
      expect(tokens[2].position).to eq(10)
    end
  end

  describe "complex expressions" do
    it "tokenizes a full JQL query" do
      input = 'project = "My Project" AND status IN (Open, Closed) ORDER BY created DESC'
      types = token_types(input)
      expect(types).to eq(%i[
        string equals quoted_string
        and
        string in lparen string comma string rparen
        order by string desc
        eof
      ])
    end

    it "tokenizes custom field references" do
      types = token_types("cf[10001] = value")
      expect(types).to eq(%i[string lbracket number rbracket equals string eof])
    end
  end
end
