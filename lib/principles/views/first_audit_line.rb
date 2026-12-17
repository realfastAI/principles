# typed: strict
# frozen_string_literal: true

require_relative "invocation"
require_relative "prompts"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # The session-start line asking for one background subagent to run a first full audit, while any principle
    # awaits one, or in a Pi session, which has no subagents, for the Pi extension's principles_first_audit tool. It
    # counts them and names none, so its length stays fixed however many there are.
    class FirstAuditLine
      # pi_tool says whether the Pi extension runs this session's reports, and so its tool the audit.
      #: (Invocation, ?pi_tool: bool) -> void
      def initialize(invocation, pi_tool: false)
        @invocation = invocation
        @pi_tool = pi_tool
        freeze
      end

      # The line, as a list of none or one, for count principles awaiting a first full audit, at the session's start
      # from source: startup, resume, clear or compact. A resumed or compacted session may have a subagent running
      # already from the line its context began with, so its line gives the count alone and asks for none.
      #: (Integer, String) -> Array[String]
      def lines(count, source)
        return [] if count.zero?

        counted = count == 1 ? "1 principle has" : "#{count} principles have"
        [%w[resume compact].include?(source) ? started_already(counted, count) : asked(counted)]
      end

      private

      #: (String, Integer) -> String
      def started_already(counted, count)
        Prompts.text("start-a-session/start-no-second-first-audit", counted:, them: count == 1 ? "it" : "one")
      end

      #: (String) -> String
      def asked(counted)
        command = @invocation.in_project("show-first-audit-brief")
        return Prompts.text("start-a-session/hand-the-first-audit-to-the-pi-tool", counted:, command:) if @pi_tool

        Prompts.text("start-a-session/hand-the-first-audit-to-a-subagent", counted:, command:)
      end
    end
  end
end
