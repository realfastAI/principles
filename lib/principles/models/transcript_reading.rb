# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "../data/transcript_reading_marker"
require_relative "../data/claude_code_transcripts"
require_relative "agreed_window"
require_relative "recurring_costs"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Whether the person agreed that this tool may read the project's Claude Code transcripts. A transcript holds
    # the person's words and the session's whole work, so nothing reads one until they have said yes (047 R11).
    class TranscriptReading
      # transcripts are the project's, which nothing reads until the person says yes.
      #: (Data::TranscriptReadingMarker?, Data::ClaudeCodeTranscripts) -> void
      def initialize(marker, transcripts)
        @marker = marker
        @transcripts = transcripts
        freeze
      end

      # The costs that recurred in the project's transcripts; refused until the person has said yes.
      #: () -> RecurringCosts
      def recurring_costs
        refuse_while_off
        RecurringCosts.new(@transcripts)
      end

      # Whether the person has said yes.
      #: () -> bool
      def on? = @marker&.present? || false

      # Records the person's yes, refused outside git; the paths written.
      #: () -> Array[String]
      def turn_on
        marker = @marker or raise needs_git
        marker.write
        [marker.path]
      end

      # Withdraws the person's yes; the paths removed, none when there was no yes to withdraw.
      #: () -> Array[String]
      def turn_off
        marker = @marker or return []
        marker.remove ? [marker.path] : []
      end

      # Refuses while the person has not said yes, saying what to ask them and the command a yes runs.
      #: () -> void
      def refuse_while_off
        return if on?

        raise Error.new("transcript_reading_off",
                        "Reading this project's Claude Code transcripts is off until your person says yes.",
                        "Ask your person, on its own and with your recommendation, whether principles may read the " \
                        "last #{AgreedWindow::DAYS} days of this project's Claude Code transcripts, printing only " \
                        "kinds of cost, counts, times, program names and session ids, never their text; a no " \
                        "leaves this command refusing. On a yes, run #{Error::EXECUTABLE} " \
                        "turn-on-transcript-reading, then this again.")
      end

      private

      #: () -> Error
      def needs_git
        Error.new("transcript_reading_needs_git",
                  "The answer about reading transcripts is kept in the repository's common git folder, and this " \
                  "project is not in git.",
                  "Run this inside the project's git repository, or leave transcript reading off.")
      end
    end
  end
end
