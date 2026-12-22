# typed: strict
# frozen_string_literal: true

require "time"
require_relative "tool_call"
require_relative "tool_result"
require_relative "person_message"
require_relative "recurring_cost_tally"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # One transcript read in order, counting into a tally each cost its records show: it keeps the calls made so
    # far, so each result is matched to the call it answers.
    class TranscriptWalk
      # The shape the person's corrections are counted under: what was counted, not what they meant.
      CORRECTION = "the person refused a call or opened a message as a correction" #: String

      # How long a wait for a result may last before it is a cost, in seconds.
      LONG_WAIT = 120 #: Integer

      # The session a record without one is counted in. Claude Code writes sessionId on every record, so this only
      # keeps such a record countable, and no spec holds it.
      UNKNOWN_SESSION = "unknown" #: String

      # How many tool calls the transcript made in the window.
      #: Integer
      attr_reader :calls
      # How many of them a subagent made.
      #: Integer
      attr_reader :subagent_calls

      # subcommands are principles' own, which a row may name.
      #: (RecurringCostTally, ?subcommands: Array[String]) -> void
      def initialize(tally, subcommands: [])
        @tally = tally
        @subcommands = subcommands
        @made = {} #: Hash[String, ToolCall]
        @failed_last = {} #: Hash[String, Symbol?]
        @calls = 0 #: Integer
        @subagent_calls = 0 #: Integer
        @origin = RecurringCost::Origin.new(subagent: false, session: UNKNOWN_SESSION) #: RecurringCost::Origin
      end

      # Takes one record, as the host wrote it, and counts what it shows.
      #: (Hash[String, untyped]) -> void
      def take(record)
        at = time(record["timestamp"]) or return
        made_in(record)
        count(CORRECTION, at, nil) if PersonMessage.new(record).correction?
        content = record.dig("message", "content")
        return unless content.is_a?(Array)

        case record["type"]
        when "assistant" then ToolCall.in(content, at, subcommands: @subcommands).each { made(it) }
        when "user" then ToolResult.in(content, at).each { answered(it) }
        end
      end

      private

      # Notes where the record in hand was made, as the host marks it: in a subagent or the main session, and in
      # which session.
      #: (Hash[String, untyped]) -> void
      def made_in(record)
        @origin = RecurringCost::Origin.new(subagent: record["isSidechain"] == true,
                                            session: record["sessionId"]&.to_s || UNKNOWN_SESSION)
      end

      # Counts a cost of the record in hand, on the side that made it: the host marks each record of a subagent's.
      #: (String, Time, String?) -> void
      def count(shape, at, program) = @tally.count(shape, at, program, @origin)

      #: (ToolCall) -> void
      def made(call)
        @made[call.id] = call
        @calls += 1
        @subagent_calls += 1 if @origin.subagent
        scripted = call.scripted_over
        count("script written over principles output", call.at, scripted) if scripted
        retried = @failed_last[call.digest] == :cost
        count("retried an identical call after an error", call.at, call.program) if retried
      end

      # Counts an error against the call it answers, and keeps how that call, made the same way, failed last: as a
      # cost, by a principles hook's stop, or not at all. A stop is a cost only when it stops that call again.
      #: (ToolResult) -> void
      def answered(result)
        call = @made[result.call_id] or return
        waited(call, result)
        return stopped(call) if result.hook_stop?

        count(CORRECTION, result.at, nil) if result.refused_by_person?
        @failed_last[call.digest] = failed?(call, result) ? :cost : nil
      end

      # Counts what the result of call shows, each principles refusal or else its error, and whether call failed by it.
      #: (ToolCall, ToolResult) -> bool
      def failed?(call, result)
        refusals = result.refusals(call)
        return error?(call, result) if refusals.empty?

        @tally.count_refusals(call, refusals, @origin)
        result.error?
      end

      # Counts the error the result of call is, if it is one that costs, and whether it is.
      #: (ToolCall, ToolResult) -> bool
      def error?(call, result)
        error = result.error_class(call) or return false
        count("tool error, #{error}", call.at, call.program)
        true
      end

      #: (ToolCall, ToolResult) -> void
      def waited(call, result)
        return if result.at - call.at <= LONG_WAIT || call.deliberate_wait?

        count("waited over #{LONG_WAIT} s for a result", result.at, call.program)
      end

      #: (ToolCall) -> void
      def stopped(call)
        again = @failed_last[call.digest] == :hook_stop
        count("stopped again by a principles hook on the same call", call.at, call.program) if again
        @failed_last[call.digest] = :hook_stop
      end

      #: (untyped) -> Time?
      def time(stamp)
        Time.iso8601(stamp.to_s)
      rescue ArgumentError
        nil
      end
    end
  end
end
