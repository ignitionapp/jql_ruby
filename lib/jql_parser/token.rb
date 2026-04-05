# frozen_string_literal: true

module JqlParser
  Token = Struct.new(:type, :value, :position, keyword_init: true) do
    def keyword?
      KEYWORD_TYPES.include?(type)
    end

    KEYWORD_TYPES = %i[
      and or not in is was changed
      order by asc desc
      empty null
      after before during on from to
    ].freeze
  end

  module TokenType
    # delimiters
    LPAREN   = :lparen
    RPAREN   = :rparen
    COMMA    = :comma
    LBRACKET = :lbracket
    RBRACKET = :rbracket
    DOT      = :dot

    # operators
    EQUALS     = :equals
    NOT_EQUALS = :not_equals
    LT         = :lt
    GT         = :gt
    LTEQ       = :lteq
    GTEQ       = :gteq
    LIKE       = :like
    NOT_LIKE   = :not_like
    BANG       = :bang

    # keywords
    AND     = :and
    OR      = :or
    NOT     = :not
    IN      = :in
    IS      = :is
    WAS     = :was
    CHANGED = :changed
    ORDER   = :order
    BY      = :by
    ASC     = :asc
    DESC    = :desc
    EMPTY   = :empty
    NULL    = :null
    AFTER   = :after
    BEFORE  = :before
    DURING  = :during
    ON      = :on
    FROM    = :from
    TO      = :to

    # literals
    STRING        = :string
    QUOTED_STRING = :quoted_string
    NUMBER        = :number

    # special
    EOF = :eof
  end
end
