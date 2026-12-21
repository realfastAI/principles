# typed: strict
# frozen_string_literal: true

require_relative "invocation"
require_relative "prompts"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # The passages changed members' edits changed beside, on the passages' own lines, as list-member-problems'
    # history names each, "PRINCIPLE: MEMBER_ID": what a line naming one asks, and the full audit of each principle
    # they carry, which acknowledging the row that lists the edit does not judge.
    class PassagesEditedBeside
      # The last field of the line naming a passage a member's edit changed beside, on the passage's own line.
      LAST_FIELD = "unchanged, its line edited beside it"

      # The passages named in members, list-member-problems' "members", each under its "history".
      #: (Array[Hash[String, untyped]]) -> PassagesEditedBeside
      def self.of(members) = new(members.flat_map { it.dig("history", "edited_beside").to_a })

      # names is each passage as "PRINCIPLE: MEMBER_ID", as a member's history or a one-member request names it.
      #: (Array[String]) -> void
      def initialize(names)
        @names = names
        freeze
      end

      # The fields of the line naming each passage: its principle, its id and LAST_FIELD.
      #: () -> Array[Array[String]]
      def rows = @names.map { [*principle_and_id(it), LAST_FIELD] }

      # The line saying what a line naming a passage edited beside asks, then the full audit of each principle such
      # lines name, once each, through invocation; none when no member names one.
      #: (Invocation) -> Array[String]
      def asks(invocation)
        audits = audits(invocation)
        return [] if audits.empty?

        [Prompts.text("report-after-a-commit/a-line-ending-edited-beside-asks-to-judge-its-passage"), *audits]
      end

      # The full audit of each principle the names carry, once each, through invocation.
      #: (Invocation) -> Array[String]
      def audits(invocation) = @names.map { principle_and_id(it).first }.uniq.map { invocation.full_audit(it) }

      private

      # A name's principle and passage id: a principle id holds no ": ", so one in a passage's opening stays in its id.
      #: (String) -> [String, String]
      def principle_and_id(name)
        principle, id = name.split(": ", 2)
        [principle.to_s, id.to_s]
      end
    end
  end
end
