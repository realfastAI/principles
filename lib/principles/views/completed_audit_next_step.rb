# typed: strict
# frozen_string_literal: true

require_relative "audit_changes"
require_relative "audit_commit"
require_relative "invocation"
require_relative "principle_with_changed_members"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # A completed audit's next step, from what it changed and how to commit it: commit and report, and re-audit each
    # other principle with members changed in those files. Its own members' changes need no second audit, since its
    # record judged them.
    class CompletedAuditNextStep
      #: (Invocation) -> void
      def initialize(invocation)
        @invocation = invocation
        freeze
      end

      # The next step after an audit completed with changes, committed as commit says.
      #: (AuditChanges, AuditCommit | AuditCommit::ByHand) -> String
      def to_s(changes, commit)
        ["#{commit.next_step} report the outcome to the project's owner.\n",
         others_changed(changes.other_changed)].join.chomp
      end

      private

      # The other principles with members changed in the files this audit changed, each to re-audit, or one member's
      # edit to acknowledge; the agent judges which. Nothing when there are none.
      #: (Array[PrincipleWithChangedMembers]) -> String
      def others_changed(others)
        return "" if others.empty?

        commands = others.map { |each| "#{@invocation.full_audit(each.principle_id)}\n" }
        "The files this audit changed hold changed or broken members of other principles, from its fixes or from " \
          "edits before them, listed under " \
          "other_principles_with_changed_members. Repair a broken one from show-principle's repair_with. To " \
          "acknowledge one member's edit instead, add --member MEMBER to its audit. Re-audit each:\n#{commands.join}"
      end
    end
  end
end
