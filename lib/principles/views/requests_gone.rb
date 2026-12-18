# typed: strict
# frozen_string_literal: true

require "time"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # What a read of the logged requests says of those removed, so that the agent never takes a gap in the log for
    # nothing sent, or a member a removed request held for one that never reached it.
    class RequestsGone
      # count is how many were removed, sent since, when given, as a clause such as "ID's last completed audit, at
      # TIME"; oldest_kept is when the oldest request kept was written, or nil when none is.
      #: (count: Integer, oldest_kept: Time?, ?since: String?) -> void
      def initialize(count:, oldest_kept:, since: nil)
        @count = count
        @oldest_kept = oldest_kept
        @since = since
        freeze
      end

      # The one field saying it, or none while none is gone.
      #: () -> Hash[String, String]
      def to_h = lines.to_h { ["requests_gone", it] }

      # The same as the one line a short form prints, or none while none is gone.
      #: () -> Array[String]
      def lines = @count.positive? ? [text] : []

      NONE = new(count: 0, oldest_kept: nil) #: RequestsGone

      private

      #: () -> String
      def text
        sent = ", sent since #{@since}" if @since
        oldest = @oldest_kept ? "The oldest kept was written at #{@oldest_kept.utc.iso8601}." : "None is kept."
        "Requests gone from the log#{sent}: #{@count}. What they held is unknown, so a member not seen here may have " \
          "been in one. #{oldest}"
      end
    end
  end
end
