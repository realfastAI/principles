# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The fixes audits before the last one kept with a reason, oldest first, as a full audit's request lists them to
    # ask whether each kind of problem came back. A principle's history grows with every audit, so it lists the newest
    # few and counts the rest.
    class EarlierFixes
      # The most fixes a request lists. Every principle in this repository fits whole, at six at most on 2026-12-02,
      # and at 350 to 520 bytes a fix the list stays near 5 KB however long the history grows.
      LISTED_AT_MOST = 10 #: Integer

      # fixes are each one, oldest first.
      #: (Array[Hash[String, untyped]]) -> void
      def initialize(fixes)
        @fixes = fixes
        freeze
      end

      # The newest fixes a request lists, oldest first.
      #: () -> Array[Hash[String, untyped]]
      def listed = @fixes.last(LISTED_AT_MOST)

      # How many older fixes it leaves out.
      #: () -> Integer
      def left_out = [@fixes.size - LISTED_AT_MOST, 0].max
    end
  end
end
