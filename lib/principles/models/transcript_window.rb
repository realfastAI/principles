# typed: strict
# frozen_string_literal: true

require "time"
require "json"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The records of a transcript that a count reads: those timed at or after the window's start that hold a tool
    # call, a tool result or the person's message. A transcript can run to hundreds of megabytes, so a line is told
    # by its text before it is parsed, and a line of another kind or an older time is never parsed.
    class TranscriptWindow
      # The text a line holding a tool call, a tool result or the person's message carries.
      COUNTED = ['"tool_use"', '"tool_result"', '"kind":"human"'].freeze #: Array[String]

      #: (Time) -> void
      def initialize(since)
        @since = since.utc.iso8601(3) #: String
        freeze
      end

      # The records in lines that a count reads, as the transcript gives them.
      #: (Enumerable[String]) -> Enumerable[Hash[String, untyped]]
      def records(lines)
        lines.lazy.filter_map do |line|
          next unless COUNTED.any? { line.include?(it) }

          time = line[/"timestamp":"([^"]+)"/, 1]
          record(line) if time && time >= @since
        end
      end

      private

      # A line as the JSON object it holds, or nil when it holds none.
      #: (String) -> Hash[String, untyped]?
      def record(line)
        value = JSON.parse(line)
        value if value.is_a?(Hash)
      rescue JSON::ParserError
        nil
      end
    end
  end
end
