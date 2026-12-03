# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # What one completed audit fixed and resolved, each with its reason, which a later full audit asks about: whether
    # each kind of problem came back.
    class RecordedFixes
      # fixed are the findings the audit fixed, as the next full audit lists them; resolved, the prior findings it
      # resolved, as its record keeps them; audited_at, when the audit was answered.
      #: (Array[Hash[String, untyped]], Array[Hash[String, untyped]], audited_at: String?) -> void
      def initialize(fixed, resolved, audited_at:)
        @fixed = fixed
        @resolved = resolved
        @audited_at = audited_at
        freeze
      end

      # When the audit was answered; nil for a record written before it kept the time.
      #: String?
      attr_reader :audited_at

      # Each finding fixed, then each prior finding resolved, as the next full audit lists them.
      #: () -> Array[Hash[String, untyped]]
      def to_a = [*@fixed, *@resolved.map { { "finding_id" => it["id"], **it.except("id") } }]

      # Each of them as a later audit lists it among earlier audits' fixes: its id, when its audit was, its problem
      # and its reason.
      #: () -> Array[Hash[String, untyped]]
      def dated
        to_a.map { |fix| { **fix.slice("finding_id"), "audited_at" => @audited_at, **fix.slice("problem", "reason") } }
      end
    end
  end
end
