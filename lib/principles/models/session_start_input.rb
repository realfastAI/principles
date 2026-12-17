# typed: strict
# frozen_string_literal: true

require "json"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The JSON a SessionStart hook is given on stdin, as far as report-at-session-start reads it: the source the
    # session started from. Input that is not JSON, or names no source a host sends, reads as a startup, since a
    # hook reports what it can rather than refuse.
    class SessionStartInput
      # The sources a SessionStart hook names.
      SOURCES = %w[startup resume clear compact].freeze #: Array[String]

      # The source the session started from: startup, resume, clear or compact.
      #: String
      attr_reader :source

      # The session and the directory it started in, as the hook's input names them; nil when it names none.
      #: String?
      attr_reader :session_id, :cwd

      #: (String) -> void
      def initialize(text)
        given = parsed(text)
        fields = given.is_a?(Hash) ? given : {} #: Hash[String, untyped]
        @source = SOURCES.include?(fields["source"]) ? fields["source"].to_s : "startup" #: String
        @session_id = named(fields["session_id"]) #: String?
        @cwd = named(fields["cwd"]) #: String?
        freeze
      end

      # Whether the conversation goes on from one that had the lines a startup prints, though a compaction may have
      # dropped them.
      #: () -> bool
      def goes_on? = %w[resume compact].include?(@source)

      private

      #: (untyped) -> String?
      def named(value) = value.is_a?(String) && !value.empty? ? value : nil

      #: (String) -> untyped
      def parsed(text)
        JSON.parse(text)
      rescue JSON::ParserError
        nil
      end
    end
  end
end
