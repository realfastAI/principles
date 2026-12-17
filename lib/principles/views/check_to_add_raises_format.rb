# typed: strict
# frozen_string_literal: true

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # One line beside a correction request, where giving a finding a check_to_add would raise the record to a format
    # earlier releases cannot audit, so the agent decides it as the submit's refusal would have it decided, before it
    # writes one. AuditRecordCompletionRaises asks instead where the prior finding decisions raise the record already.
    class CheckToAddRaisesFormat
      # read_from is the oldest release that audits the record once raised.
      #: (from: Integer, to: Integer, read_from: String) -> void
      def initialize(from:, to:, read_from:)
        @from = from
        @to = to
        @release = read_from
        freeze
      end

      #: () -> Hash[String, String]
      def to_h
        { "check_to_add_raises_format" => "A check_to_add raises the audit record from format #{@from} to #{@to}. If " \
                                          "others use principles here and your user can answer, ask them first " \
                                          "whether everyone is on #{@release} or later, since no earlier release " \
                                          "can rewrite it or start an audit on it. If nobody can answer now, leave " \
                                          "it null and open your report with the check you left out." }
      end
    end
  end
end
