# typed: strict
# frozen_string_literal: true

require "json"
require_relative "../error"
require_relative "../prose_list"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The findings an open audit raised that its correction has not decided yet. Only the open record holds them, so a
    # fresh assessment, which replaces that record, must raise each again: this tool refuses one left out rather than
    # carry it, since a finding not decided has no action or reason to stay open with.
    class UndecidedFindings
      # Those record holds while it is open, none once completed or with no record.
      #: (AuditRecord?) -> UndecidedFindings
      def self.of(record)
        open = record&.open? || false
        new(open ? record.to_h.fetch("findings") : [], principle_id: record&.principle_id.to_s,
                                                       correction_kept: open && !record.correction.nil?)
      end

      # entries are the findings as the open record holds them; correction_kept says whether that record keeps the
      # correction that decides them, as one an earlier release wrote does not.
      #: (Array[Hash[String, untyped]], principle_id: String, correction_kept: bool) -> void
      def initialize(entries, principle_id:, correction_kept:)
        @entries = entries
        @principle_id = principle_id
        @correction_kept = correction_kept
        freeze
      end

      # Refuses raised, a fresh assessment's findings, unless each undecided one is among them, by its id and its
      # problem: every audit may call its first finding F1, so the id alone could pass another finding off as it.
      #: (Array[Hash[String, untyped]]) -> void
      def refuse_left_out(raised)
        again = raised.map { it.values_at("id", "problem") }
        left_out = @entries.reject { again.include?(it.values_at("id", "problem")) }
        return if left_out.empty?

        raise Error.new("undecided_findings_left_out", message(left_out), repair,
                        fields: left_out.map { { "pointer" => "/findings", "problem" => "lacks #{named(it)}" } })
      end

      private

      #: (Array[Hash[String, untyped]]) -> String
      def message(left_out)
        "#{@principle_id}'s open audit raised #{ProseList.new(left_out.map { named(it) })}, not decided yet, and " \
          "this assessment would replace that audit without raising #{left_out.one? ? "it" : "them"} again"
      end

      # A finding by its id and problem, as an answer gives them.
      #: (Hash[String, untyped]) -> String
      def named(entry) = "#{entry.fetch("id")} (#{JSON.generate(entry["problem"])})"

      # To decide them in the open correction, when the record keeps one to print, or to raise them again.
      #: () -> String
      def repair
        return "Give #{raised_again}" unless @correction_kept

        "Decide each in the `/dispositions` of that audit's open correction instead. To print it to fill and submit: " \
          "#{Error::EXECUTABLE} show-open-correction #{@principle_id}\n" \
          "Only if submit-answer refuses that correction with stale_map or undeclared_move, as the map changed " \
          "during this audit, give #{raised_again}"
      end

      #: () -> String
      def raised_again
        "each again in this answer's `/findings`, with the same id and problem, and decide it in the correction that " \
          "follows: disagreed, its reason saying why, when it no longer holds."
      end
    end
  end
end
