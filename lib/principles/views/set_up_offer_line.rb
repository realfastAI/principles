# typed: strict
# frozen_string_literal: true

require_relative "invocation"
require_relative "prompts"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # The session-start line asking the agent to offer setting principles up, while a full audit has completed and
    # nothing in the project has every session check the principles. It counts the audited principles and names none,
    # so its length stays fixed, and it records no decline, so it asks again at each start until setup (019 F5, F7).
    class SetUpOfferLine
      #: (Invocation) -> void
      def initialize(invocation)
        @invocation = invocation
        freeze
      end

      # The line, as a list of none or one, for count audited principles at the session's start from source:
      # startup, resume, clear or compact; at resume and compact, the facts alone.
      #: (Integer, String) -> Array[String]
      def lines(count, source)
        return [] if count.zero?

        counted = if count == 1 then "1 audited principle, and nothing in the project has every session check it"
                  else "#{count} audited principles, and nothing in the project has every session check them"
                  end
        return [Prompts.text("start-a-session/name-the-principles-nothing-checks", counted:)] if resumed?(source)

        [Prompts.text("start-a-session/ask-to-set-principles-up",
                      counted:, command: @invocation.in_project("show-meta-principle-passage"))]
      end

      private

      # Whether the session resumed or was compacted, so its context began with the line asking already, and asking
      # again would interrupt the task in hand.
      #: (String) -> bool
      def resumed?(source) = %w[resume compact].include?(source)
    end
  end
end
