# typed: strict
# frozen_string_literal: true

require_relative "../prose_list"
require_relative "audit_record"

module Principles
  module Models
    # What an audit record written with --keep-format leaves out: the history of the prior findings it closes, and each
    # check_to_add an accepted assessment gave a prior finding, which the correction completing it cannot set to null;
    # and the one wording of which they are and what that costs, shared by a refusal's routes and a kept write's result.
    class LeftOutToKeepFormat
      # history_of and checks_of are the ids of the findings whose history, and whose check, it leaves out.
      #: (history_of: Array[String], checks_of: Array[String]) -> void
      def initialize(history_of:, checks_of:)
        @history_of = history_of
        @checks_of = checks_of
        freeze
      end

      #: () -> bool
      def none? = !history? && @checks_of.empty?

      # Whether it leaves out any finding's history, which only submitting the same answers again can add back.
      #: () -> bool
      def history? = @history_of.any?

      # Leaving it out, as a route not yet taken says it.
      #: () -> String
      def leaving = [(closed("closing") if history?), (checks("leaving") if @checks_of.any?)].compact.join(" and ")

      # What leaving out history costs, if it does; a check's cost is that the finding's next move is not listed.
      #: () -> String?
      def cost = ("later audits will not show #{@history_of.one? ? "that fix" : "those fixes"}" if history?)

      # Having left it out, the cost and how to give a check again, as a write's result says it.
      #: () -> String
      def to_s = [checks_left_out, history_left_out].compact.join(" ")

      # record as it is written without it, each finding whose check it leaves out open still, with all else it says.
      #: (AuditRecord) -> AuditRecord
      def omitted_from(record)
        fields = record.without_resolved_history.to_h
        findings = fields.fetch("findings").map { @checks_of.include?(it["id"]) ? it.except("check_to_add") : it }
        AuditRecord.new(fields.merge("findings" => findings))
      end

      private

      #: () -> String?
      def checks_left_out
        return if @checks_of.empty?

        "It #{checks("left")}. To add it back once your user agrees to the raise, give it again in the next full " \
          "audit's still_holds decision."
      end

      #: () -> String?
      def history_left_out = ("It #{closed("closed")}; #{cost}." if history?)

      #: (String) -> String
      def closed(verb) = "#{verb} #{ProseList.new(@history_of)} without #{@history_of.one? ? "its" : "their"} history"

      #: (String) -> String
      def checks(verb) = "#{verb} out the check_to_add your assessment gave #{ProseList.new(@checks_of)}"
    end
  end
end
