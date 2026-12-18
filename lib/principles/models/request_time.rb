# typed: strict
# frozen_string_literal: true

require "time"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # When a captured request was sent, as its index line gives it, in ISO 8601 UTC to the millisecond, the form the
    # host writes, so a time written with an offset sorts beside the rest as text. A timestamp that is not ISO 8601
    # gives none rather than a guess. Times compare as they were sent, one with none after every one with a time.
    class RequestTime
      include Comparable

      #: (String?) -> void
      def initialize(timestamp)
        @timestamp = timestamp
        freeze
      end

      # The time in ISO 8601 UTC, or nil for none or one that does not parse.
      #: () -> String?
      def utc
        timestamp = @timestamp
        return unless timestamp

        Time.iso8601(timestamp).utc.iso8601(3)
      rescue ArgumentError
        nil
      end

      # Whether it was sent after time; never so for none.
      #: (Time) -> bool
      def after?(time)
        sent = utc
        !sent.nil? && sent > time.utc.iso8601(3)
      end

      # Earlier first, and none after every time.
      #: (RequestTime) -> Integer
      def <=>(other) = sort_key <=> other.sort_key

      protected

      # A time with one, as its UTC text sorts, before one without.
      #: () -> [Integer, String]
      def sort_key
        sent = utc
        sent ? [0, sent] : [1, ""]
      end
    end
  end
end
