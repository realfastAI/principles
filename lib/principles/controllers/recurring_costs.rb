# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../views/recurring_costs_result"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # list-recurring-costs: the costs that recurred in the project's recent Claude Code sessions, by shape and count,
    # never their text, for the agent to pick one harness change from (047). It writes nothing.
    class RecurringCosts < Command
      # CommandRoutes routes only list-recurring-costs here.
      #: (String, String?, Hash[String, untyped]) -> untyped
      def call(command, _id, options)
        naming_the_executable do
          unknown(command) unless command == "list-recurring-costs"
          next pointer if options["short"]

          counted = @project.transcript_reading.recurring_costs.counted(now: Time.now)
          shape = options["calls"]
          shape ? calls(counted, shape) : listed(counted)
        end
      end

      private

      # The line a session start prints: nothing until the person has said yes, or when no cost recurred.
      #: () -> Views::Lines
      def pointer
        reading = @project.transcript_reading
        return Views::Lines.new(stdout: "", stderr: "", status: 0) unless reading.on?

        counted = reading.recurring_costs.counted(now: Time.now)
        Views::RecurringCostsResult.new.pointer(days: counted.days, counts: counted.rows.map(&:count),
                                                stopped_early: counted.unread.any?,
                                                listing: invocation.without_project.in_project("list-recurring-costs"))
      end

      # The calls counted under one shape, handed to the view as plain values.
      #: (Models::RecurringCosts::Counted, String) -> Hash[String, untyped]
      def calls(counted, shape)
        calls = counted.calls_of(shape).map { [it.at, it.origin.subagent, it.origin.session, it.program] }
        Views::RecurringCostsResult.new.calls(window: window(counted), shape:, calls:)
      end

      # What the window held, handed to the view as plain values.
      #: (Models::RecurringCosts::Counted) -> Hash[String, untyped]
      def listed(counted)
        rows = counted.rows.map { [it.count, it.subagents, it.latest, it.shape, it.programs] }
        Views::RecurringCostsResult.new.listed(window: window(counted), rows:)
      end

      # What the window held, as the view states it.
      #: (Models::RecurringCosts::Counted) -> Views::RecurringCostsResult::Window
      def window(counted)
        Views::RecurringCostsResult::Window.new(days: counted.days, transcripts: counted.transcripts,
                                                tool_calls: [counted.tool_calls, counted.subagent_calls],
                                                unread: counted.unread)
      end
    end
  end
end
