# typed: strict
# frozen_string_literal: true

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # One line, where submit-answer wrote a completed audit record at a lower format than the one it replaced: why it
    # fell and who reads it, since a record is written at the lowest format its contents need and a person who meets
    # the lower number in a diff can take it for damage. It speaks of the format alone, so it stays true beside
    # AuditRecordFormatKept, which names any history left out.
    class AuditRecordFormatFell
      #: (String, from: Integer, to: Integer) -> void
      def initialize(id, from:, to:)
        @id = id
        @from = from
        @to = to
        freeze
      end

      #: () -> Hash[String, String]
      def to_h
        { "format_fell" => "#{@id}'s audit record went from format #{@from} to #{@to}, since what it now holds needs " \
                           "no later one. A lower format damages nothing: every copy of principles that read the " \
                           "record before reads it now." }
      end
    end
  end
end
