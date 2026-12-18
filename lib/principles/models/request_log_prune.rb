# typed: strict
# frozen_string_literal: true

require_relative "../data/request_logging_folder"
require_relative "request_log_size"
require_relative "request_logging_guard"
require_relative "session_launch"
require_relative "time_budget"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Removes the oldest logged requests and responses in the project's own folder while they take more than the limit
    # a person set, so logging can stay on. What it removes cannot be brought back, so it removes none without a limit
    # it can read, while the launch file logs no request, or while git does not ignore the folder.
    class RequestLogPrune
      # How long a session's start may wait for it, in seconds, from when this is made, so listing the log and asking
      # git count too; the next start removes the rest. On a 2.1 GB stand-in of 12,000 files, the listing took about
      # 0.1 s and git under 0.1 s, and removing 9,345 files took the whole start 2.6 s against 0.4 s with no limit.
      SECONDS = 2

      #: (Data::RequestLoggingFolder, RequestLoggingGuard, RequestLogSize, ?clock: ^() -> (Float | Integer)) -> void
      def initialize(folder, guard, size, clock: TimeBudget::MONOTONIC)
        @folder = folder
        @guard = guard
        @size = size
        @budget = TimeBudget.new(SECONDS, clock:) #: TimeBudget
        freeze
      end

      # Removes the oldest files until the log takes the share of its limit RequestLogSize leaves, once it is over it.
      #: () -> void
      def run
        return unless @folder.size_limit.bytes && SessionLaunch.new(@folder).logs_requests?

        files = @size.logged_files
        excess = @size.excess(files)
        remove_oldest(files, excess) if excess.positive? && @guard.unguarded_refusal.nil?
      end

      private

      # Removes files, oldest first, until excess bytes are gone or the time is spent.
      #: (Array[Data::CapturedRequests::CapturedFile], Integer) -> void
      def remove_oldest(files, excess)
        before_the_newest_request(files).each do |file|
          break if excess <= 0 || @budget.spent?

          excess -= file.bytes if removed?(file)
        end
      end

      # Whether file is gone, whichever start removed it; one that cannot be removed is left, and the next goes.
      #: (Data::CapturedRequests::CapturedFile) -> bool
      def removed?(file)
        @folder.remove_request(file.name)
        true
      rescue SystemCallError
        false
      end

      # The files written before the newest request, oldest first, so that request and its response always stay.
      #: (Array[Data::CapturedRequests::CapturedFile]) -> Array[Data::CapturedRequests::CapturedFile]
      def before_the_newest_request(files)
        newest = files.select { it.name.end_with?(".request.json") }.map(&:modified_at).max
        files.select { newest.nil? || it.modified_at < newest }.sort_by { [it.modified_at, it.name] }
      end
    end
  end
end
