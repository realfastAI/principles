# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../models/record_format_raise"
require_relative "../views/parts_index_result"
require_relative "../views/record_format_within_reach"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # The index of a full audit's request, which FullAuditRequest hands over for start-audit: its parts with how to
    # answer them, or, while the audit's correction is open, how to answer that.
    class AuditIndex < Command
      # principle_id names the principle audited.
      #: (Models::Project, tool: RunningTool, principle_id: String) -> void
      def initialize(project, tool:, principle_id:)
        super(project, tool: tool)
        @id = principle_id
      end

      # The index of request, as shown, with how to answer it, and, where an answer could raise the record past what an
      # older copy reads, the line saying submit-answer will ask first. Given read, the parts the agent judges from
      # printed together, they are printed beside it.
      #: (Hash[String, untyped], Views::AssessmentRequest, ?read: Hash[String, untyped]?) -> Hash[String, untyped]
      def printed(shown, request, read: nil)
        result = Views::PartsIndexResult.new(invocation)
        record = @audit_records.find(@id)
        within_reach = Views::RecordFormatWithinReach.new(@id, **Models::RecordFormatRaise.within_reach(record))
        index = read ? result.read_to_judge(shown, request, read) : result.printed(shown, request)
        printed = index.merge(within_reach.to_h)
        correction = record&.correction or return printed
        result.correcting(printed, @id, correction.request_id)
      end
    end
  end
end
