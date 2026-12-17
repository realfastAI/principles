# typed: strict
# frozen_string_literal: true

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # What list-member-problems adds, while requests are logged, for each member too short to find in a logged
    # request: it lists each under too_short_to_scan, and its next_action asks for the move that widens each, after
    # every other action here, since the member's own text is as fresh as before, and before how to update an outdated
    # copy, whose last line a person pastes.
    class MembersTooShortToScan
      # members is each such member by its principle, id and the move-member options that widen it, placeholders
      # left to fill; invocation names the commands.
      #: (Invocation, Array[Hash[String, String]]) -> void
      def initialize(invocation, members)
        @invocation = invocation
        @members = members
        freeze
      end

      # The field listing them, beside list-member-problems' others; nothing when there are none.
      #: () -> Hash[String, untyped]
      def field = @members.empty? ? {} : { "too_short_to_scan" => @members.map { it.slice("principle", "id") } }

      # A line asking to widen each, with the move that does it.
      #: () -> Array[String]
      def lines = @members.map { widen(it) }

      private

      # The line asking to widen member, with the move that does it.
      #: (Hash[String, String]) -> String
      def widen(member)
        principle = member.fetch("principle")
        id = member.fetch("id")
        "#{id} of #{principle} has no line long enough to find in a logged request, so the scan cannot show " \
          "whether it reached the agent; widen it to take in a longer line: " \
          "#{@invocation.in_project("move-member", principle, id, usage: member.fetch("move"))}"
      end
    end
  end
end
