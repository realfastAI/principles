# typed: strict
# frozen_string_literal: true

require_relative "../data/request_logging_folder"
require_relative "requested_size_limit"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The size of the project's own request log, and the limit a person set on it. The user-level folder, which
    # holds every project's requests, has none.
    class RequestLogSize
      FOLDER = Data::RequestLoggingFolder
      # The limit a log that holds no request yet is given when no number is.
      DEFAULT_BYTES = 2_000_000_000
      # How much of the limit a removal leaves, in percent.
      PERCENT_LEFT = 90
      # How the host ends the name of each file it writes for a request.
      LOGGED = %w[.request.json .response.json].freeze #: Array[String]

      #: (Data::RequestLoggingFolder) -> void
      def initialize(folder)
        @folder = folder
        freeze
      end

      # Keeps the limit asked for and gives the names of the files written: the number given; none, taking a limit
      # off; or, when neither is given, the limit there is, or the default for a log with none that holds no request
      # yet. A log that already holds requests gets no limit nobody asked for, since one would delete some of them.
      #: (RequestedSizeLimit) -> Array[String]
      def limit_to(requested)
        take_limit_off if requested.none?
        return [] if requested.none?

        bytes = requested.bytes || first_limit or return []
        @folder.write_size_limit(bytes)
        [FOLDER::SIZE_LIMIT]
      end

      # Removes the limit's file, if it is there, and gives its name.
      #: () -> Array[String]
      def take_limit_off
        return [] unless @folder.holds?(FOLDER::SIZE_LIMIT)

        @folder.remove(FOLDER::SIZE_LIMIT)
        [FOLDER::SIZE_LIMIT]
      end

      # The limit, the bytes the logged requests and responses take, how many of them the next session start removes,
      # and whether the limit's file cannot be read.
      #: () -> { max_bytes: Integer?, log_bytes: Integer, excess_bytes: Integer, unreadable: bool }
      def facts
        limit = @folder.size_limit
        files = logged_files
        { max_bytes: limit.bytes, log_bytes: files.sum(&:bytes), excess_bytes: excess(files),
          unreadable: limit.unreadable? }
      end

      # How many of files' bytes to remove, 0 while they are within the limit or there is none: once over it, all
      # above 90% of it, so a log at its limit does not lose a few requests at every start.
      #: (Array[Data::CapturedRequests::CapturedFile]) -> Integer
      def excess(files)
        limit = @folder.size_limit.bytes
        taken = files.sum(&:bytes)
        limit && taken > limit ? taken - (limit * PERCENT_LEFT / 100) : 0
      end

      # The request and response files the host wrote in the project's own folder, whatever else is put there.
      #: () -> Array[Data::CapturedRequests::CapturedFile]
      def logged_files = @folder.captured_files.select { |file| LOGGED.any? { file.name.end_with?(it) } }

      private

      # The default while no limit's file is there and no request is logged; nil otherwise.
      #: () -> Integer?
      def first_limit
        limit = @folder.size_limit
        DEFAULT_BYTES unless limit.bytes || limit.unreadable? || @folder.requests.any_request?
      end
    end
  end
end
