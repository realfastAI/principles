# typed: strict
# frozen_string_literal: true

require_relative "logged_request_scan"
require "json"

module Principles
  # Every file and process this tool reads or writes. data/CLAUDE.md owns the boundary.
  module Data
    # The folder the host writes each request it sends to, at the path an OTEL_LOG_RAW_API_BODIES file: entry names:
    # each request and response file, and its index, one line per response naming the session and both files.
    class CapturedRequests
      INDEX = "index.jsonl"
      REQUEST = ".request.json"

      # A file the host wrote under requests/: its name there, its size and when it was last written.
      class CapturedFile
        #: String
        attr_reader :name
        #: Integer
        attr_reader :bytes
        #: Time
        attr_reader :modified_at

        #: (name: String, bytes: Integer, modified_at: Time) -> void
        def initialize(name:, bytes:, modified_at:)
          @name = name
          @bytes = bytes
          @modified_at = modified_at
          freeze
        end
      end

      # One line of the host's index: the session, when, and the paths of the request and response files it names.
      class IndexLine
        #: String
        attr_reader :session_id, :timestamp, :request_file, :response_file

        #: (Hash[String, String]) -> void
        def initialize(fields)
          @session_id = fields.fetch("session_id") #: String
          @timestamp = fields.fetch("timestamp") #: String
          @request_file = fields.fetch("request_file") #: String
          @response_file = fields.fetch("response_file") #: String
          freeze
        end

        # The names under requests/ of the request and response files it names, since it names them by full paths.
        #: () -> Array[String]
        def file_names = [@request_file, @response_file].map { it.split("/").last.to_s }
      end

      # shown_as is the folder as a result names it: relative to the project for its own folder, absolute elsewhere.
      #: (String, ?shown_as: String) -> void
      def initialize(path, shown_as: path)
        @path = path
        @shown_as = shown_as
        freeze
      end

      # A file here, by its name, as a result names it.
      #: (String) -> String
      def shown(name) = "#{@shown_as}/#{name}"

      # Every file the host wrote under requests/, but its index, sorted by name; never a link, whose target may be
      # elsewhere, nor a file deleted while this lists them, as another session's prune may.
      #: () -> Array[CapturedFile]
      def captured_files
        names = Dir.exist?(@path) ? Dir.children(@path).sort : []
        (names - [INDEX]).filter_map { |name| captured_file(name) }
      end

      # Whether the host wrote a request file here, among only's names when given, reading the file details of each
      # candidate only until one is a file, so it costs the same however many requests are logged.
      #: (?only: Array[String]?) -> bool
      def any_request?(only: nil)
        names = only || (Dir.exist?(@path) ? Dir.each_child(@path) : []) #: Enumerable[String]
        names.any? { |name| name.end_with?(REQUEST) && File.file?(File.join(@path, name)) }
      end

      # Each line of the host's index, leaving out a line that is not a JSON object naming a session and its files.
      #: () -> Array[IndexLine]
      def index_lines
        path = File.join(@path, INDEX)
        File.file?(path) ? IndexLines.new(File.read(path)).lines : []
      end

      # Removes one file the host wrote directly under requests/, refusing any other name, an index line's included,
      # so a line naming a path elsewhere or the index itself cannot reach it. One already gone is as removed, since
      # two sessions starting at once may both remove it.
      #: (String) -> void
      def remove_request(name)
        unless name.match?(%r{\A[^/]+\z}) && !%w[. ..].include?(name) && name != INDEX
          raise ArgumentError, "not a captured file under requests/: #{name.inspect}"
        end

        File.delete(File.join(@path, name))
      rescue Errno::ENOENT
        nil
      end

      # The requests the host captured here, scanned by jq and rg: those only names, by name, when given.
      #: (?only: Array[String]?) -> LoggedRequestScan
      def scan(only: nil) = LoggedRequestScan.new(@path, only: only)

      private

      # The file name here, or nil for one that is gone or is not a regular file.
      #: (String) -> CapturedFile?
      def captured_file(name)
        stat = File.lstat(File.join(@path, name))
        CapturedFile.new(name: name, bytes: stat.size, modified_at: stat.mtime.utc) if stat.file?
      rescue Errno::ENOENT
        nil
      end
    end

    # The host's index text read as lines, shared by the folder and its stand-in.
    class IndexLines
      FIELDS = %w[session_id timestamp request_file response_file].freeze #: Array[String]

      #: (String) -> void
      def initialize(text)
        @text = text
        freeze
      end

      #: () -> Array[CapturedRequests::IndexLine]
      def lines
        @text.each_line.filter_map do |line|
          fields = JSON.parse(line)
          next unless fields.is_a?(Hash) && FIELDS.all? { |field| fields[field].is_a?(String) }

          CapturedRequests::IndexLine.new(fields)
        rescue JSON::ParserError
          nil
        end
      end
    end
  end
end
