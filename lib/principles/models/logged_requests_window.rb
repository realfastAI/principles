# typed: strict
# frozen_string_literal: true

require "time"
require_relative "audit_record"
require_relative "captured_sessions"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Which logged requests a full audit's logged_requests part reads, as the agent chose with --logged-requests:
    # every one, or those written since the principle's last completed audit, since scanning every request took
    # 82 s on a 1.86 GB log (037).
    class LoggedRequestsWindow
      # The value that reads only the requests written since the last completed audit.
      SINCE_LAST_AUDIT = "since-last-audit" #: String
      # The value that reads every logged request.
      ALL = "all" #: String
      # About how long a read that opens any request takes before their size matters, and then per GB of them: six
      # reads of 30.6 MB to 2.12 GB, 5.5 s to 106 s on one machine, each fit within 1.25 times (037, 2026-12-15).
      SECONDS_BEFORE_SIZE = 4 #: Integer
      SECONDS_PER_GB = 50 #: Integer
      # About how long a read that opens none takes: 1.3 s on that machine.
      SECONDS_WITH_NONE = 1 #: Integer

      # value is --logged-requests as given, nil when not given; last_completed the principle's last completed audit's
      # record, or nil.
      #: (String?, AuditRecord?) -> void
      def initialize(value, last_completed)
        @chosen = !value.nil? #: bool
        @since_last_audit = value == SINCE_LAST_AUDIT #: bool
        at = last_completed&.fixes&.audited_at
        @audited_at = (Time.iso8601(at).utc if at) #: Time?
        freeze
      end

      # Whether the agent chose a window, rather than asking which there are.
      #: () -> bool
      def chosen? = @chosen

      # Each window the agent may choose from captured, by its value: since-last-audit, with when that audit was, while
      # the principle has a completed one, and all; each with the request files it reads, their bytes, the seconds
      # a scan of them is estimated to take and, while any is gone, how many of its requests were removed, from the
      # files' details and the host's index alone.
      #: (CapturedSessions) -> Hash[String, Hash[String, untyped]]
      def offered(captured)
        since = @audited_at
        windows = {} #: Hash[String, Hash[String, untyped]]
        windows[SINCE_LAST_AUDIT] = { "since" => since.iso8601, **sized(captured, since) } if since
        windows.merge(ALL => sized(captured, nil))
      end

      # Whether it asks for the requests since a last completed audit the principle does not have.
      #: () -> bool
      def without_an_audit? = @since_last_audit && @audited_at.nil?

      # When the requests whose removal it counts were sent after: the last completed audit, or nil, which counts every
      # one ever removed, where the agent chose to read every request or there is no such audit.
      #: () -> Time?
      def counts_removed_after = (@audited_at unless @chosen && !@since_last_audit)

      # When the requests it reads were written after: the last completed audit, or nil for every request.
      #: () -> Time?
      def written_after = (@audited_at if @since_last_audit)

      private

      # The request files captured since time, or every one when nil, their bytes, the whole seconds a scan of them is
      # estimated to take, and how many are gone, left out while none is.
      #: (CapturedSessions, Time?) -> Hash[String, Integer]
      def sized(captured, time)
        tally = captured.requests_tally(time)
        removed = captured.removed_requests(time)
        { "request_files" => tally.files, "bytes" => tally.bytes, "estimated_seconds" => estimated_seconds(tally),
          **(removed.positive? ? { "removed_requests" => removed } : {}) }
      end

      # The whole seconds a read of the request files tally counts is estimated to take.
      #: (CapturedSessions::Tally) -> Integer
      def estimated_seconds(tally)
        return SECONDS_WITH_NONE if tally.files.zero?

        (SECONDS_BEFORE_SIZE + (tally.bytes * SECONDS_PER_GB / 1e9)).ceil
      end
    end
  end
end
