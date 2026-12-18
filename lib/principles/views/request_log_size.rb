# typed: strict
# frozen_string_literal: true

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # The size of the project's request log and the limit on it, with what they mean for the person and the command
    # that sets one.
    class RequestLogSize
      FILE = ".principles/request-logging/size-cap.json"
      # The fewest bytes each unit is used for.
      UNITS = { "GB" => 1_000_000_000, "MB" => 1_000_000 }.freeze #: Hash[String, Integer]

      # excess_bytes is how many bytes the next session start removes, and limiting the command that turns request
      # logging on with a limit of N GB.
      #: (max_bytes: Integer?, log_bytes: Integer, excess_bytes: Integer, unreadable: bool, limiting: String) -> void
      def initialize(max_bytes:, log_bytes:, excess_bytes:, unreadable:, limiting:)
        @max_bytes = max_bytes
        @log_bytes = log_bytes
        @excess_bytes = excess_bytes
        @unreadable = unreadable
        @limiting = limiting
        freeze
      end

      # bytes as a person reads them, to two places: 2 GB, 345.6 MB or 70 bytes.
      #: (Integer) -> String
      def self.words(bytes)
        unit, size = UNITS.find { |_, least| bytes >= least }
        return "#{bytes} bytes" unless unit && size

        "#{format("%.2f", bytes.fdiv(size)).sub(/\.?0+\z/, "")} #{unit}"
      end

      #: () -> Hash[String, untyped]
      def to_h = { "max_bytes" => @max_bytes, "log_bytes" => @log_bytes, "says" => says }

      private

      #: () -> String
      def says
        limit = @max_bytes or return "#{unlimited} It holds #{words(@log_bytes)}. #{smaller} To limit it: #{@limiting}"

        "This project's request log is limited to #{words(limit)} and holds #{words(@log_bytes)}. #{removal} " \
          "#{smaller} --max-gb none takes the limit off. To change it: #{@limiting}"
      end

      # What a limit of N GB would remove, since any N below what the log holds deletes at the next start; on an empty
      # log, no N removes anything, so only what N is.
      #: () -> String
      def smaller
        return "N is the GB the log may take." if @log_bytes.zero?

        "N is the GB the log may take. Any N below #{words(@log_bytes)} has the next session start remove the " \
          "oldest requests until 90% of N is left."
      end

      # What a session's start removes to keep to the limit.
      #: () -> String
      def removal
        rule = "Each session start removes the oldest requests and responses once it holds more than that, until 90% " \
               "of the limit is left."
        return rule unless @excess_bytes.positive?

        "#{rule} It does now, so the next session start removes about #{words(@excess_bytes)}."
      end

      #: () -> String
      def unlimited
        return "This project's request log has no size limit, so it keeps growing." unless @unreadable

        "#{FILE} cannot be read, so this project's request log has no size limit until you set it again."
      end

      #: (Integer) -> String
      def words(bytes) = self.class.words(bytes)
    end
  end
end
