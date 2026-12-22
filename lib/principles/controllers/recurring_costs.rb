# typed: strict
# frozen_string_literal: true

require "time"

require_relative "command"
require_relative "../models/refusals_per_audit"
require_relative "../views/counted_call"
require_relative "../views/recurring_costs_result"
require_relative "../views/refusals_per_audit_result"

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
          next refusals(options) if options["refusals_per_audit"]
          next pointer if options["short"]

          shape = options["calls"]
          shape ? calls(count, shape) : listed(count)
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

      # The costs the project's transcripts show in the window, read now for up to budget seconds, starting at since
      # when the agent gave it.
      #: (?since: Time?, ?budget: Float) -> Models::RecurringCosts::Counted
      def count(since: nil, budget: Models::RecurringCosts::BUDGET)
        @project.transcript_reading.recurring_costs.counted(now: Time.now, since:, budget:)
      end

      # The calls counted under one shape, handed to the view as plain values.
      #: (Models::RecurringCosts::Counted, String) -> Hash[String, untyped]
      def calls(counted, shape)
        calls = counted.calls_of(shape).map { made(it) }
        Views::RecurringCostsResult.new.calls(window: window(counted), shape:, calls:)
      end

      # Every principles refusal the window held, whole or in short as options ask. The window starts at the time
      # --since gives, if any, which it then names.
      #: (Hash[String, untyped]) -> (Hash[String, untyped] | Views::Lines)
      def refusals(options)
        since = (Time.iso8601(options["since"]) if options["since"])
        counted = count(since:, budget: Models::RecurringCosts::REFUSALS_BUDGET)
        result = refusals_per_audit(counted, window(counted, since:))
        options["short"] ? result.in_short : result.to_h
      end

      # The refusals counted and the audits completed in window, handed to the view as plain values.
      #: (Models::RecurringCosts::Counted, Views::RecurringCostsResult::Window) -> Views::RefusalsPerAuditResult
      def refusals_per_audit(counted, window)
        refusals = counted.refusals.map { |code, call| [made(call), code] }
        per_audit = Models::RefusalsPerAudit.new(refusals: refusals.size, transcripts: counted.transcripts,
                                                 all_read: counted.unread.empty?,
                                                 audits: @project.audit_records.completed_since(counted.since))
        Views::RefusalsPerAuditResult.new(window:, refusals:, audits: per_audit.audits, per_audit: per_audit.rate,
                                          known_from: Models::RefusalsPerAudit::KNOWN_FROM)
      end

      # What the window held, handed to the view as plain values.
      #: (Models::RecurringCosts::Counted) -> Hash[String, untyped]
      def listed(counted)
        rows = counted.rows.map { [it.count, it.subagents, it.latest, it.shape, it.programs] }
        Views::RecurringCostsResult.new.listed(window: window(counted), rows:)
      end

      # A call as the view names it.
      #: (Models::RecurringCost::Call) -> Views::CountedCall
      def made(call)
        Views::CountedCall.new(at: call.at, subagent: call.origin.subagent, session: call.origin.session,
                               program: call.program)
      end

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
