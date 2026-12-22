# typed: strict
# frozen_string_literal: true

require "time"

require_relative "command"
require_relative "../models/refusals_by_command_and_code"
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
          next pointer(named: options.key?("project")) if options["short"]

          options["calls"] ? calls(options) : listed(count)
        end
      end

      private

      # The line a session start prints: nothing until the person has said yes, or when no cost recurred.
      # named says whether the run was given --project, which its command then names; a session start gives none and
      # runs in the project.
      #: (named: bool) -> Views::Lines
      def pointer(named:)
        reading = @project.transcript_reading
        return Views::Lines.new(stdout: "", stderr: "", status: 0) unless reading.on?

        counted = count
        printing = named ? invocation : invocation.without_project
        Views::RecurringCostsResult.new.pointer(days: counted.days, counts: counted.rows.map(&:count),
                                                stopped_early: counted.unread.any?,
                                                listing: printing.in_project("list-recurring-costs"))
      end

      # The costs the project's transcripts show in the window, read now for up to budget seconds, starting at since
      # when the agent gave it, with options beside it, which its refusal repeats.
      #: (?since: Time?, ?options: Array[String], ?budget: Float) -> Models::RecurringCosts::Counted
      def count(since: nil, options: [], budget: Models::RecurringCosts::BUDGET)
        costs = @project.transcript_reading.recurring_costs
        costs.counted(Models::AgreedWindow.new(now: Time.now, since:, options:), budget:)
      end

      # The calls behind a line this command printed, or a shape alone, handed to the view as plain values; refused,
      # beside what the window held, when there are none.
      #: (Hash[String, untyped]) -> Hash[String, untyped]
      def calls(options)
        counted, window = counted_since(options)
        shape = Views::RecurringCostsResult.shape_in(options["calls"])
        calls = calls_behind(options["calls"], shape, counted)
        raise none_counted(shape, counted, options).including("window" => window.line) if calls.empty?

        Views::RecurringCostsResult.new.calls(window:, shape:, calls: calls.map { made(it) })
      end

      # The refusal of a shape no call was counted under, naming the lines of the refusals in short that hold it, its
      # commands reading the window --since gave.
      #: (String, Models::RecurringCosts::Counted, Hash[String, untyped]) -> Error
      def none_counted(shape, counted, options)
        lines = by_command(counted).rows.map { |_, command, code| Views::RefusalsPerAuditResult.line(command, code) }
        counted.none_counted(shape, lines:, since: options["since"])
      end

      # The refusals counted, by the command refused and the code.
      #: (Models::RecurringCosts::Counted) -> Models::RefusalsByCommandAndCode
      def by_command(counted)
        Models::RefusalsByCommandAndCode.new(counted.refusals.map { |code, call| [call.program.to_s, code] })
      end

      # The calls counted that a printed line stands for: one command's refusals of a code, or a shape's.
      #: (String, String, Models::RecurringCosts::Counted) -> Array[Models::RecurringCost::Call]
      def calls_behind(line, shape, counted)
        program, code = Views::RefusalsPerAuditResult.refusal_in(line)
        program && code ? counted.refused(program, code) : counted.calls_of(shape)
      end

      # What the window held from the time --since gives, if any, which it then names, read for as long as a command no
      # session start waits on may take.
      #: (Hash[String, untyped]) -> [Models::RecurringCosts::Counted, Views::RecurringCostsResult::Window]
      def counted_since(options)
        since = (Time.iso8601(options["since"]) if options["since"])
        counted = count(since:, options: beside_since(options), budget: Models::RecurringCosts::UNWAITED_BUDGET)
        [counted, window(counted, since:)]
      end

      # The words of the options --since may stand beside, as the agent gave them.
      #: (Hash[String, untyped]) -> Array[String]
      def beside_since(options)
        return ["--calls", options["calls"]] if options["calls"]

        ["--refusals-per-audit", *("--short" if options["short"])]
      end

      # Every principles refusal the window held, whole or in short as options ask.
      #: (Hash[String, untyped]) -> (Hash[String, untyped] | Views::Lines)
      def refusals(options)
        counted, window = counted_since(options)
        result = refusals_per_audit(counted, window)
        return result.to_h unless options["short"]

        met = by_command(counted)
        result.in_short(rows: met.listed, left_out: [met.left_out, met.left_out_refusals],
                        listing: refusals_listing(options["since"]))
      end

      # The command that lists each refusal, over the window --since started when the agent gave it.
      #: (String?) -> String
      def refusals_listing(since)
        invocation.in_project("list-recurring-costs", options: ["--refusals-per-audit", *(["--since", since] if since)])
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
