# typed: strict
# frozen_string_literal: true

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # One principle whose audit record a later copy wrote, at a format this copy cannot rewrite, so its audits and
    # acknowledgements wait on an upgrade, which list-member-problems states instead of offering them;
    # RecordsWaitingOnAnUpgrade says how to update once for every one.
    class RecordWaitingOnAnUpgrade
      # newest is the newest format this copy rewrites.
      #: (principle: String, format: Integer, first_release: String, newest: Integer) -> void
      def initialize(principle:, format:, first_release:, newest:)
        @principle = principle
        @format = format
        @first_release = first_release
        @newest = newest
        freeze
      end

      #: String
      attr_reader :principle
      #: Integer
      attr_reader :format
      #: String
      attr_reader :first_release

      # As list-member-problems lists it under records_waiting_on_an_upgrade.
      #: () -> Hash[String, untyped]
      def to_h = { "principle" => @principle, **record_format }

      # As list-principles marks the principle's row: the format alone, since its next_action says once how to update,
      # where the whole line on each row repeated it.
      #: () -> Hash[String, Hash[String, untyped]]
      def marker = { "record_waiting_on_an_upgrade" => record_format }

      # The record's format and the release that first wrote it.
      #: () -> Hash[String, untyped]
      def record_format = { "format" => @format, "format_first_release" => @first_release }

      #: () -> String
      def to_s
        "#{@principle}'s audit record is format #{@format}, first written by release #{@first_release}; this copy " \
          "rewrites up to format #{@newest}, so its audits and acknowledgements wait on an upgrade."
      end
    end
  end
end
