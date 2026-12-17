# typed: strict
# frozen_string_literal: true

require_relative "time_budget"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # A project's transcripts read within a time budget, the newest first, knowing what it left unread. One
    # transcript can outlast the whole budget, so reading stops inside one too.
    class TranscriptsInTime
      # What the budget left unread: :newest_part of the last transcript read, since each is read from its oldest
      # record, and :oldest, the transcripts last written before it; empty when all was read.
      #: Array[Symbol]
      attr_reader :unread

      #: (Data::ClaudeCodeTranscripts, TimeBudget) -> void
      def initialize(transcripts, budget)
        @transcripts = transcripts
        @budget = budget
        @unread = [] #: Array[Symbol]
      end

      # Each transcript's lines since a time, until the budget is spent. The clock is read before each line, since
      # a line no count reads takes time too.
      #: (Time) { (Enumerable[String]) -> void } -> void
      def each_transcript(since, &)
        @transcripts.each_transcript(since) do |lines|
          break if spent_before?(:oldest)

          yield lines.lazy.take_while { !spent_before?(:newest_part) }
        end
      end

      private

      # Whether the budget is spent, noting as unread the part that was to be read next.
      #: (Symbol) -> bool
      def spent_before?(part)
        spent = @budget.spent?
        @unread << part if spent
        spent
      end
    end
  end
end
