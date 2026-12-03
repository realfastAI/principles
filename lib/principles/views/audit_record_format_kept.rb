# typed: strict
# frozen_string_literal: true

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # One line, where submit-answer --keep-format wrote a completed audit record: the format it wrote, the one it
    # replaced and the oldest release of principles that reads it, so the agent can tell whether the teammates it kept
    # the format for can read the record it commits, and, as the raise words it, each prior finding it closed without
    # history, whose fix later audits will not show.
    class AuditRecordFormatKept
      #: (String, from: Integer, to: Integer, read_from: String, dropped: String?) -> void
      def initialize(id, from:, to:, read_from:, dropped:)
        @id = id
        @from = from
        @to = to
        @read_from = read_from
        @dropped = dropped
        freeze
      end

      #: () -> Hash[String, String]
      def to_h
        { "format_kept" => "This wrote #{@id}'s audit record at format #{@to}, was #{@from}; principles " \
                           "#{@read_from} and later read it.#{" #{@dropped}" if @dropped}" }
      end
    end
  end
end
