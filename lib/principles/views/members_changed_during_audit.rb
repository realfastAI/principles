# typed: strict
# frozen_string_literal: true

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # The audited principle's members that changed during a completed audit, as its result names them: each member
    # added to the map during the audit, which no assessment read, so the next full audit assesses it (T69).
    class MembersChangedDuringAudit
      #: (?added: Array[String]) -> void
      def initialize(added: [])
        @added = added
        freeze
      end

      # The fields as printed: the members added, only when there are some.
      #: () -> Hash[String, untyped]
      def to_h = @added.empty? ? {} : { "members_added_awaiting_assessment" => @added }
    end
  end
end
