# typed: strict
# frozen_string_literal: true

require_relative "../data/request_logging_folder"
require_relative "../data/user_request_logging_folder"
require_relative "../data/captured_requests"
require_relative "captured_sessions"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # This project's logged requests: the folder they are read from, and the sessions kept there. The host writes
    # them to the project's own folder for a launch with its launch file, and to the user-level folder, beside every
    # other project's, while request logging is on in the user's own settings.
    class LoggedRequestsHere
      #: (Data::RequestLoggingFolder, registry: SessionRegistry?, user_folder: Data::UserRequestLoggingFolder?) -> void
      def initialize(folder, registry:, user_folder:)
        @folder = folder
        @registry = registry
        @user_folder = user_folder
        freeze
      end

      # The requests read, and the sessions kept: the user-level folder's, kept to the sessions registered here, once
      # its index names one; this project's own folder's, all kept, otherwise, since the hook registers a session
      # launched with the launch file too, whose requests the host writes there.
      #: () -> [Data::CapturedRequests, Array[String]?]
      def read
        registered = registered_sessions
        user = user_requests_holding(registered)
        user ? [user, registered] : [@folder.requests, nil]
      end

      # What the host captured among the requests read, of the kept sessions alone when the folder holds others'.
      #: () -> CapturedSessions
      def captured
        requests, kept = read
        everything = CapturedSessions.new(requests.captured_files, requests.index_lines)
        kept ? everything.of(kept) : everything
      end

      # The scan of the requests read, those of the kept sessions alone when the folder holds other sessions', and
      # given written_after, those written after it alone.
      #: (?written_after: Time?) -> Data::LoggedRequestScan
      def scan(written_after: nil)
        requests, kept = read
        return requests.scan(only: captured.requests_written_after(written_after)) if written_after

        kept ? requests.scan(only: captured.file_names) : requests.scan
      end

      # Whether a request is captured among those read, of the kept sessions alone when the folder holds others',
      # reading one request's file details at most, so it costs the same however many are logged.
      #: () -> bool
      def any_request?
        requests, kept = read
        kept_files = requests.index_lines.select { kept.include?(it.session_id) }.flat_map(&:file_names) if kept
        requests.any_request?(only: kept_files)
      end

      # Which folder the requests are read from, and the files and bytes the project's own folder holds that were not
      # read, with how many of its requests were removed: none while that folder is the one read.
      #: () -> Hash[String, untyped]
      def folders
        user_read = !read.last.nil?
        files = user_read ? @folder.captured_files : []
        tally = CapturedSessions::Tally.new(files: files.size, bytes: files.sum(&:bytes))
        removed = CapturedSessions.new(files, user_read ? @folder.index_lines : []).removed_requests
        { "read" => user_read ? "user_folder" : "project_folder",
          "unread_in_project_folder" => { **tally.to_h, "removed_requests" => removed } }
      end

      private

      # The sessions registered here, read only while the user-level folder exists.
      #: () -> Array[String]
      def registered_sessions = @user_folder&.exist? ? @registry&.session_ids || [] : []

      # The user-level folder's requests, when its index names any of registered; nil otherwise.
      #: (Array[String]) -> Data::CapturedRequests?
      def user_requests_holding(registered)
        requests = @user_folder&.requests if registered.any?
        requests if requests&.index_lines&.any? { registered.include?(it.session_id) }
      end
    end
  end
end
