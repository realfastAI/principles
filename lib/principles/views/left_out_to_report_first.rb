# typed: strict
# frozen_string_literal: true

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # What submit-answer --keep-format left out of a completed audit record, as AuditRecordFormatKept ends on it: the
    # prior findings closed without history and each accepted check_to_add, to say first in the report, since nobody
    # agreed to that cost, and the way to add history back, or that there is none, so the agent does not look for one.
    class LeftOutToReportFirst
      REPORT_FIRST = "Open your report with this." #: String

      # left_out names what was left out and what that costs; restorable is whether submitting the same answers again
      # over the earlier record could add history back, nil where none was left out.
      #: (String, restorable: bool?) -> void
      def initialize(left_out, restorable:)
        @left_out = left_out
        @restorable = restorable
        freeze
      end

      #: () -> String
      def to_s
        return "#{@left_out} That history cannot be added back. #{REPORT_FIRST}" if @restorable == false

        "#{@left_out} #{REPORT_FIRST}#{" #{way_back}" if @restorable}"
      end

      private

      # Committing first keeps the record just written, should the answers be refused over the earlier one.
      #: () -> String
      def way_back
        "If your user then agrees to the raise, add that history back: commit this record, restore from git the one " \
          "before it, and submit the same answers again, the last with --raise-format. That works only while no " \
          "member's text has changed since this audit and git holds that earlier record."
      end
    end
  end
end
