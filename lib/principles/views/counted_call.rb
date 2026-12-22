# typed: strict
# frozen_string_literal: true

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # One call list-recurring-costs counted in a transcript, named without its text.
    class CountedCall
      # How list-recurring-costs prints a time: to the minute, in UTC.
      MINUTE = "%m-%d %H:%M UTC" #: String

      # The principles command the call ran, or nil for the person's own message.
      #: String?
      attr_reader :program

      # at is when it was made, and session the id of its session, in which a subagent may have made it.
      #: (at: Time, subagent: bool, session: String, program: String?) -> void
      def initialize(at:, subagent:, session:, program:)
        @at = at
        @subagent = subagent
        @session = session
        @program = program
        freeze
      end

      #: () -> String
      def line
        "#{@at.utc.strftime(MINUTE)}, #{@subagent ? "subagent" : "main session"}, session #{@session}: " \
          "#{@program || "the person's own, no command"}"
      end
    end
  end
end
