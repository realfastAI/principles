# typed: strict
# frozen_string_literal: true

require_relative "audit_record_format_raised"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # One line in the correction request that follows an assessment, where completing the audit as its prior finding
    # decisions stand would raise the record to a format earlier releases cannot audit, so the agent learns it before
    # making fixes, with the routes the submit would then name. A completion that raises nothing that far prints
    # nothing.
    class AuditRecordCompletionRaises
      # read_from is the oldest release that audits the record once raised; routes, what the correction's submit then
      # offers.
      #: (String, from: Integer, to: Integer, read_from: String, routes: String) -> void
      def initialize(id, from:, to:, read_from:, routes:)
        @id = id
        @from = from
        @to = to
        @release = read_from
        @routes = routes
        freeze
      end

      #: () -> Hash[String, String]
      def to_h
        { "completion_raises_format" => "Completing this audit as its prior finding decisions stand would raise " \
                                        "#{@id}'s audit record from format #{@from} to #{@to}; principles before " \
                                        "#{@release} could not #{AuditRecordFormatRaised::OLDER_RELEASES}. #{@routes}" }
      end
    end
  end
end
