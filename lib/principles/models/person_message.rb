# typed: strict
# frozen_string_literal: true

require_relative "tool_result"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # A message in a transcript, whose text is read only to tell whether the person opened it as a correction, and
    # is never printed. The host marks the person's own messages, apart from a task's notice or another agent's.
    class PersonMessage
      # The words a message opens with to count as a correction. What the person meant stays the agent's to judge.
      OPENING = /\A\s*(?:no\b|nope|don'?t|stop|wrong|not\s|why\s(?:did|are|is)|i\ssaid|again|
                        you\s(?:forgot|missed|didn'?t)|wait\b|that'?s\snot)/ix #: Regexp

      #: (Hash[String, untyped]) -> void
      def initialize(record)
        @person = record.dig("origin", "kind") == "human" #: bool
        @text = ToolResult.text_of(record.dig("message", "content")) #: String
        freeze
      end

      # Whether the person wrote it and opened it as a correction.
      #: () -> bool
      def correction? = @person && OPENING.match?(@text)
    end
  end
end
