# typed: strict
# frozen_string_literal: true

require_relative "agreed_window"
require_relative "transcript_walk"
require_relative "recurring_cost_tally"
require_relative "transcript_window"
require_relative "command_steps"
require_relative "time_budget"
require_relative "transcripts_in_time"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The costs that recurred in a project's recent Claude Code sessions, counted from its transcripts over a window
    # of days by shape, program and time, never keeping their text (047).
    class RecurringCosts
      # How many seconds reading may take before it stops: a session start waits on it (047 R9).
      BUDGET = 5.0 #: Float

      # How many seconds reading may take when no session start waits on it: a rate is not known from part of a window,
      # and a line the count prints must find its calls.
      UNWAITED_BUDGET = 60.0 #: Float

      # What the window held: how many transcripts and tool calls it read, how many of those calls
      # subagents made, each cost that recurred, the calls counted under each shape, and what its time budget left
      # unread.
      class Counted
        #: Integer
        attr_reader :transcripts, :tool_calls, :subagent_calls
        # When the window starts.
        #: Time
        attr_reader :since
        #: Array[RecurringCost]
        attr_reader :rows
        # As TranscriptsInTime#unread names it.
        #: Array[Symbol]
        attr_reader :unread

        #: (since: Time, walks: Array[TranscriptWalk], tally: RecurringCostTally,
        #|  unread: Array[Symbol]) -> void
        def initialize(since:, walks:, tally:, unread:)
          @since = since
          @transcripts = walks.size #: Integer
          @tool_calls = walks.sum(&:calls) #: Integer
          @subagent_calls = walks.sum(&:subagent_calls) #: Integer
          @rows = tally.rows #: Array[RecurringCost]
          @tally = tally
          @unread = unread
          freeze
        end

        # How many days back a window goes at most.
        #: () -> Integer
        def days = AgreedWindow::DAYS

        # Each call counted under shape, whether or not it recurred, the oldest first.
        #: (String) -> Array[RecurringCost::Call]
        def calls_of(shape) = @tally.calls_of(shape)

        # Each call by program that was refused with code, the oldest first.
        #: (String, String) -> Array[RecurringCost::Call]
        def refused(program, code) = @tally.refused(program, code)

        # The refusal of what was given for a shape when no call was counted under it, as RecurringCostTally says it.
        #: (String, lines: Array[String], ?since: String?) -> Error
        def none_counted(given, lines:, since: nil) = @tally.none_counted(given, lines:, since:)

        # Each principles refusal counted, with its code, the oldest first.
        #: () -> Array[[String, RecurringCost::Call]]
        def refusals = @tally.refusals
      end

      #: (Data::ClaudeCodeTranscripts) -> void
      def initialize(transcripts)
        @transcripts = transcripts
        freeze
      end

      # The costs counted in window, up to now, reading the newest transcripts first until budget seconds pass.
      #: (AgreedWindow, ?budget: Float | Integer, ?clock: ^() -> (Float | Integer)) -> Counted
      def counted(window, budget: BUDGET, clock: TimeBudget::MONOTONIC)
        tally = RecurringCostTally.new
        in_time = TranscriptsInTime.new(@transcripts, TimeBudget.new(budget, clock:))
        walks = read(in_time, window.since, tally)
        Counted.new(since: window.since, walks:, tally:, unread: in_time.unread)
      end

      private

      # Each transcript since a time, walked with its costs counted into tally.
      #: (TranscriptsInTime, Time, RecurringCostTally) -> Array[TranscriptWalk]
      def read(transcripts, since, tally)
        window = TranscriptWindow.new(since)
        subcommands = CommandSteps.load.commands.map(&:name)
        walks = [] #: Array[TranscriptWalk]
        transcripts.each_transcript(since) { walks << walked(window.records(it), tally, subcommands) }
        walks
      end

      # One transcript's records walked, its costs counted into tally.
      #: (Enumerable[Hash[String, untyped]], RecurringCostTally, Array[String]) -> TranscriptWalk
      def walked(records, tally, subcommands)
        walk = TranscriptWalk.new(tally, subcommands:)
        records.each { walk.take(it) }
        walk
      end
    end
  end
end
