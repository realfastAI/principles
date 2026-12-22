# typed: strict
# frozen_string_literal: true

require_relative "counted_call"
require_relative "problem_lines"
require_relative "recurring_costs_result"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # list-recurring-costs --refusals-per-audit's result: every principles refusal in the window, whole or in lines,
    # beside the audits that completed in it.
    class RefusalsPerAuditResult
      # Why the rate is not known, by the name Models::RefusalsPerAudit gives it.
      NOT_KNOWN = { part_unread: "not every transcript in the window was read in the time allowed",
                    no_transcript_read: "no transcript read in the window",
                    few_audits: "under %d audits completed in the window" }.freeze #: Hash[Symbol, String]

      # A line of in_short, with its count or without: the principles commands refused, then the code.
      COMMAND_AND_CODE = /\A(?:\d+ )?(principles(?! refused,).*), code ([a-z_]+)\z/ #: Regexp

      # The commands and the code a line of in_short names, or nil for any other line.
      #: (String) -> Array[String?]?
      def self.refusal_in(line) = COMMAND_AND_CODE.match(line)&.captures

      # What a line of in_short says past its count: the principles commands refused, then the code.
      #: (String, String) -> String
      def self.line(command, code) = "#{command}, code #{code}"

      # refusals are each the call refused and its code, the oldest first; audits is how many completed in the window,
      # and per_audit the refusals per audit, or its name in NOT_KNOWN; known_from is the fewest audits it is known for.
      #: (window: RecurringCostsResult::Window, refusals: Array[[CountedCall, String]],
      #|  audits: Integer, per_audit: Float | Symbol, known_from: Integer) -> void
      def initialize(window:, refusals:, audits:, per_audit:, known_from:)
        @window = window
        @refusals = refusals
        @audits = audits
        @per_audit = per_audit
        @known_from = known_from
        freeze
      end

      # Each refusal as --calls names a call, then its code, with the counts and the rate.
      #: () -> Hash[String, untyped]
      def to_h
        { "status" => "refusals_per_audit_listed",
          "window" => @window.line,
          "refusals" => @refusals.map { |call, code| "#{call.line}, code #{code}" },
          "refusal_count" => @refusals.size,
          "audits_completed" => @audits,
          "refusals_per_audit" => not_known || @per_audit,
          "wrote" => [] }
      end

      # The rate and what it was counted from, then rows, how often a command was refused with a code, then how
      # many more rows were left_out and the refusals they hold, and listing, the command that lists each refusal in
      # the same window.
      #: (rows: Array[[Integer, String, String]], left_out: [Integer, Integer], listing: String) -> Lines
      def in_short(rows:, left_out:, listing:)
        rate = not_known ? "Refusals per audit #{not_known}." : "#{@per_audit} refusals per audit, an estimate:"
        counted = "#{RecurringCostsResult.of(@refusals.size, "refusal")}, " \
                  "#{RecurringCostsResult.of(@audits, "audit")} completed."
        lines = ["#{rate} #{counted} #{@window.line}", *by_command_and_code(rows, left_out, listing)]
        Lines.new(stdout: "#{lines.join("\n")}\n", stderr: "", status: 0)
      end

      private

      # That the rate is not known and why; nil when it is.
      #: () -> String?
      def not_known
        per_audit = @per_audit
        "not known: #{format(NOT_KNOWN.fetch(per_audit), @known_from)}" if per_audit.is_a?(Symbol)
      end

      # A line for each row, then what was left out, if any, and how to see each refusal; none when nothing was refused.
      #: (Array[[Integer, String, String]], [Integer, Integer], String) -> Array[String]
      def by_command_and_code(rows, left_out, listing)
        return [] if rows.empty?

        [*rows.map { |count, command, code| "#{count} #{self.class.line(command, code)}" },
         "#{not_shown(*left_out)}Each refusal by its time and session: #{listing}"]
      end

      # How many rows were left out and the refusals they hold; nothing when none was.
      #: (Integer, Integer) -> String
      def not_shown(rows, refusals)
        return "" if rows.zero?

        "#{RecurringCostsResult.of(rows, "more row")} not shown, holding " \
          "#{RecurringCostsResult.of(refusals, "refusal")}. "
      end
    end
  end
end
