# typed: strict
# frozen_string_literal: true

require "time"

require_relative "command"
require_relative "../models/refusals_per_audit"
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

          since = (Time.iso8601(options["since"]) if options["since"])
          counted = count(since:)
          next refusals(counted, since) if options["refusals_per_audit"]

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

        counted = count
        Views::RecurringCostsResult.new.pointer(days: counted.days, counts: counted.rows.map(&:count),
                                                stopped_early: counted.unread.any?,
                                                listing: invocation.without_project.in_project("list-recurring-costs"))
      end

      # The costs the project's transcripts show in the window, read now, starting at since when the agent gave it.
      #: (?since: Time?) -> Models::RecurringCosts::Counted
      def count(since: nil) = @project.transcript_reading.recurring_costs.counted(now: Time.now, since:)

      # The calls counted under one shape, handed to the view as plain values.
      #: (Models::RecurringCosts::Counted, String) -> Hash[String, untyped]
      def calls(counted, shape)
        calls = counted.calls_of(shape).map { made(it) }
        Views::RecurringCostsResult.new.calls(window: window(counted), shape:, calls:)
      end

      # Every principles refusal the window held, handed to the view as plain values.
      # since is the start the agent gave, if any, which the window names.
      #: (Models::RecurringCosts::Counted, Time?) -> Hash[String, untyped]
      def refusals(counted, since)
        refusals = counted.refusals.map { |code, call| [*made(call), code] }
        per_audit = Models::RefusalsPerAudit.new(refusals: refusals.size,
                                                 audits: @project.audit_records.completed_since(counted.since))
        Views::RecurringCostsResult.new.refusals(window: window(counted, since:), refusals:, audits: per_audit.audits,
                                                 per_audit: per_audit.ratio,
                                                 known_from: Models::RefusalsPerAudit::KNOWN_FROM)
      end

      # What the window held, handed to the view as plain values.
      #: (Models::RecurringCosts::Counted) -> Hash[String, untyped]
      def listed(counted)
        rows = counted.rows.map { [it.count, it.subagents, it.latest, it.shape, it.programs] }
        Views::RecurringCostsResult.new.listed(window: window(counted), rows:)
      end

      # A call as the view names it: its time, whether a subagent made it, its session and its program.
      #: (Models::RecurringCost::Call) -> [Time, bool, String, String?]
      def made(call) = [call.at, call.origin.subagent, call.origin.session, call.program]

      # What the window held, as the view states it.
      #: (Models::RecurringCosts::Counted, ?since: Time?) -> Views::RecurringCostsResult::Window
      def window(counted, since: nil)
        Views::RecurringCostsResult::Window.new(days: counted.days, since:, transcripts: counted.transcripts,
                                                tool_calls: [counted.tool_calls, counted.subagent_calls],
                                                unread: counted.unread)
      end
    end
  end
end
