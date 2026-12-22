# typed: strict
# frozen_string_literal: true

require "time"
require_relative "../error"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The span of a project's transcripts one count reads, never longer than the person was told before they said yes
    # (061). TranscriptReading asks for that many days, so what is read and what was agreed to are one figure.
    class AgreedWindow
      # How many days back it reaches: recurrence needs more than one session's segment.
      DAYS = 7 #: Integer

      # When it starts.
      #: Time
      attr_reader :since

      # since is the start the agent gave, or nil for DAYS back; options are those it gave beside it, which the refusal
      # of a start before that repeats.
      #: (now: Time, ?since: Time?, ?options: Array[String]) -> void
      def initialize(now:, since: nil, options: [])
        earliest = now - (DAYS * 86_400)
        raise longer(since, options) if since && since < earliest

        @since = since || earliest #: Time
        freeze
      end

      private

      #: (Time, Array[String]) -> Error
      def longer(since, options)
        Error.new("longer_than_agreed", "--since #{since.utc.iso8601} starts more than #{DAYS} days back, and your " \
                                        "person agreed to principles reading the last #{DAYS} days of transcripts.", "")
             .ending_with([Error::RepairCommand.new(purpose: "To read the last #{DAYS} days",
                                                    command: "list-recurring-costs", values: [], options:)])
      end
    end
  end
end
