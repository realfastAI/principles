# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # How many principles refusals came per completed audit in a window, which a release's bet is read by (053), and
    # not known when part of the window or all of it went unread, so that refusals in it were not counted while its
    # audits were, or while too few audits completed for a ratio to say more than chance.
    class RefusalsPerAudit
      # The fewest completed audits a ratio is given for.
      KNOWN_FROM = 5 #: Integer

      #: Integer
      attr_reader :refusals, :audits

      # transcripts is how many were read, and all_read says whether that was every one in the window.
      #: (refusals: Integer, audits: Integer, transcripts: Integer, all_read: bool) -> void
      def initialize(refusals:, audits:, transcripts:, all_read:)
        @refusals = refusals
        @audits = audits
        @transcripts = transcripts
        @all_read = all_read
        freeze
      end

      # The refusals per completed audit, to two places, or why they are not known: :part_unread,
      # :no_transcript_read, or :few_audits while fewer than KNOWN_FROM completed.
      #: () -> (Float | Symbol)
      def rate
        return :part_unread unless @all_read
        return :no_transcript_read if @transcripts.zero?
        return :few_audits if @audits < KNOWN_FROM

        (@refusals.fdiv(@audits) * 100).round / 100.0
      end
    end
  end
end
