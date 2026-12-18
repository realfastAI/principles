# typed: strict
# frozen_string_literal: true

require_relative "audit_record_format_raised"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # What show-answer-check says of a sound answer that submit-answer refuses until the agent chooses what becomes of
    # the record's format: the raise it would make, and the routes the refusal would give, in place of a submit command
    # that would be refused.
    class AuditRecordSubmitRaises
      # read_from is the oldest release that audits the record once raised; routes, what the submit offers.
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
        { "submit_raises_format" => "Submitting this answer as it is would raise #{@id}'s audit record from format " \
                                    "#{@from} to #{@to}; principles before #{@release} could no longer " \
                                    "#{AuditRecordFormatRaised::OLDER_RELEASES}.",
          "next_action" => "This answer is sound, but submit-answer takes it only once you choose whether to make " \
                           "the raise submit_raises_format names. #{@routes}" }
      end
    end
  end
end
