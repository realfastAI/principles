# typed: strict
# frozen_string_literal: true

require_relative "turn_opening"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # How one session's context moved from its first turn opening to its last, as sent: when each was sent, how many
    # there were, and the bytes and input tokens at each end with their change, so a session whose context grew is
    # seen without reading every opening (034).
    class SessionTrend
      # openings are the session's turn openings, in the order sent, at least one.
      #: (Array[TurnOpening]) -> void
      def initialize(openings)
        @openings = openings
        freeze
      end

      #: () -> Hash[String, untyped]
      def to_h
        first = @openings.fetch(0)
        last = @openings.fetch(-1)
        { "from" => first.request_at, "to" => last.request_at, "turn_openings" => @openings.size,
          "bytes" => moved(first.parts.bytes, last.parts.bytes),
          "input_tokens" => moved(first.input_tokens, last.input_tokens) }
      end

      private

      # A count at each end, and its change, null where either end is.
      #: (Integer?, Integer?) -> Hash[String, Integer?]
      def moved(first, last) = { "first" => first, "last" => last, "change" => first && last && (last - first) }
    end
  end
end
