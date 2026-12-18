# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # How many principles refusals came per completed audit in a window, which a release's bet is read by (053), and
    # not known while too few audits completed for a ratio to say more than chance.
    class RefusalsPerAudit
      # The fewest completed audits a ratio is given for.
      KNOWN_FROM = 5 #: Integer

      #: Integer
      attr_reader :refusals, :audits

      #: (refusals: Integer, audits: Integer) -> void
      def initialize(refusals:, audits:)
        @refusals = refusals
        @audits = audits
        freeze
      end

      # The refusals per completed audit, to two places; nil while fewer than KNOWN_FROM audits completed.
      #: () -> Float?
      def ratio = ((@refusals.fdiv(@audits) * 100).round / 100.0 if @audits >= KNOWN_FROM)
    end
  end
end
