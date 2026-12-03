# typed: strict
# frozen_string_literal: true

require_relative "recorded_members"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The checks one audit record ran for its members, and what each run's review rested on and since when, as the
    # next audit and a one-member audit ask the record.
    class RecordedCheckRuns
      # members are the record's; audited_at dates a review line the record kept first; completed says whether its
      # audit completed, which an answer carrying a line forward dates it from.
      #: (RecordedMembers, audited_at: String?, completed: bool) -> void
      def initialize(members, audited_at:, completed:)
        @members = members
        @audited_at = audited_at
        @completed = completed
        freeze
      end

      # The command the record ran for the member known by key's check, as its RecordedMembers answers it, or nil
      # when it gave that check no exit status.
      #: (String) -> String?
      def run_for(key) = @members.check_run_for(key)

      # The line saying what the review of the check the record ran for the member known by key rested on, with the
      # date it was first kept: its own review_basis_since, or else the record's audited_at, which dates a line kept
      # there first. Nothing when the record ran no check for it or kept no line.
      #: (String) -> Hash[String, untyped]
      def review_for(key)
        kept = @members.check_review_as_kept(key)
        return {} unless kept.key?("review_basis")

        { "review_basis_since" => @audited_at }.merge(kept)
      end

      # That line as an answer keeping it carries it into the record it writes: as review_for dates it, from a
      # completed record; from an open one as kept, since the audit completing it dates a line first kept there, so
      # answering the same assessment again records the line as the first answer did.
      #: (String) -> Hash[String, untyped]
      def review_carried_for(key) = @completed ? review_for(key) : @members.check_review_as_kept(key)
    end
  end
end
