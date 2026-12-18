# typed: strict
# frozen_string_literal: true

require_relative "prompts"
require_relative "problem_lines"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # list-recurring-costs' result: each cost that recurred in the window, leading with its count there and its
    # latest time, since an agent read a count since the last review of 0 as a cost that had stopped (047 B6).
    class RecurringCostsResult
      # How many programs a row names, the most first.
      PROGRAMS = 3 #: Integer

      # What the agent is asked to do with the rows.
      QUESTION = Prompts.text("judge-the-recurring-costs/pick-at-most-one-harness-change") #: String

      # What reading left unread when its time budget was spent, as window says it.
      UNREAD = { newest_part: "the newest part of one transcript", oldest: "the oldest" }.freeze #: Hash[Symbol, String]

      # What the window held: its days, how many transcripts it read, how many tool calls they held and how many of
      # them subagents made, and what the time budget left unread, by its name in UNREAD, empty when all was read.
      class Window
        #: Integer
        attr_reader :days

        #: (days: Integer, transcripts: Integer, tool_calls: [Integer, Integer], unread: Array[Symbol]) -> void
        def initialize(days:, transcripts:, tool_calls:, unread:)
          @days = days
          @transcripts = transcripts
          @tool_calls = tool_calls
          @unread = unread
          freeze
        end

        # The window as a result states it.
        #: () -> String
        def line
          left = @unread.map { UNREAD.fetch(it) }.join(" and ")
          read = left.empty? ? "all read" : "#{left} left unread at the time budget"
          calls, by_subagents = @tool_calls
          "#{@days} days: #{RecurringCostsResult.of(@transcripts, "transcript")}, " \
            "#{RecurringCostsResult.of(calls, "tool call")}, #{by_subagents} of them by subagents, #{read}"
        end
      end

      # So many of a thing, its name in the singular for one.
      #: (Integer, String) -> String
      def self.of(count, thing) = "#{count} #{thing}#{"s" unless count == 1}"

      # rows are each cost's count, how many of it came in subagents, latest time, shape and programs with their
      # counts, the most first.
      #: (window: Window,
      #|  rows: Array[[Integer, Integer, Time, String, Array[[String, Integer]]]]) -> Hash[String, untyped]
      def listed(window:, rows:)
        { "status" => "recurring_costs_listed",
          "window" => window.line,
          "rows" => rows.map { row(window.days, it) },
          "question" => QUESTION,
          "wrote" => [] }
      end

      # The calls counted under one shape, the oldest first, each by its time, whether a subagent made it, its session
      # and the program it ran, or none for the person's own.
      #: (window: Window, shape: String, calls: Array[[Time, bool, String, String?]]) -> Hash[String, untyped]
      def calls(window:, shape:, calls:)
        { "status" => "recurring_cost_calls_listed",
          "window" => window.line,
          "shape" => shape,
          "calls" => calls.map { call(*it) },
          "wrote" => [] }
      end

      # The line a session start prints, pointing to the rows: how many kinds recurred, how often the largest did,
      # the command listing them and the question; nothing when none recurred. counts are the rows', the most first;
      # stopped_early says the time budget left something unread.
      #: (days: Integer, counts: Array[Integer], stopped_early: bool, listing: String) -> Lines
      def pointer(days:, counts:, stopped_early:, listing:)
        return Lines.new(stdout: "", stderr: "", status: 0) if counts.empty?

        *more, last = counts.first(PROGRAMS).map(&:to_s)
        often = more.empty? ? last : "the largest #{more.join(", ")} and #{last}"
        days_read = "#{days} days#{" (reading stopped early)" if stopped_early}"
        Lines.new(stdout: "principles: #{of(counts.size, "kind")} of cost recurred in the last #{days_read}, " \
                          "#{often} times. Read them with: #{listing}\n#{QUESTION}",
                  stderr: "", status: 0)
      end

      private

      #: (Time, bool, String, String?) -> String
      def call(at, subagent, session, program)
        "#{minute(at)}, #{subagent ? "subagent" : "main session"}, session #{session}: " \
          "#{program || "the person's own, no command"}"
      end

      #: (Time) -> String
      def minute(at) = at.utc.strftime("%m-%d %H:%M UTC")

      #: (Integer, String) -> String
      def of(count, thing) = RecurringCostsResult.of(count, thing)

      #: (Integer, [Integer, Integer, Time, String, Array[[String, Integer]]]) -> String
      def row(days, cost)
        count, subagents, latest, shape, programs = cost
        made = programs.first(PROGRAMS).map { |program, times| "#{program} #{times}" }.join(", ")
        from = made.empty? ? "" : ", from #{made}"
        "#{count} in #{days} days (#{count - subagents} main session, #{subagents} subagents), " \
          "latest #{minute(latest)}: #{shape}#{from}"
      end
    end
  end
end
