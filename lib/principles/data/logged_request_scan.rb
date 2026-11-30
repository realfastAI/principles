# typed: strict
# frozen_string_literal: true

require "json"
require "time"
require_relative "logged_request_matches"
require_relative "request_shape"

module Principles
  # Every file and process this tool reads or writes. data/CLAUDE.md owns the boundary.
  module Data
    # The requests the host captured in a request-logging folder, scanned by fast standard tools rather than Ruby:
    # LoggedRequestMatches runs the jq and rg that decode and match them. A segment is reminder inside a
    # system-reminder tag and plain outside one. jq and rg must be on PATH; Models::Feature refuses before a scan
    # runs without them.
    class LoggedRequestScan
      REQUEST = "*.request.json"
      INDEX = "index.jsonl"
      # What requests gives of each request's index line, the response file by its name here.
      INDEXED = %w[session_id query_source timestamp response_file].freeze #: Array[String]

      # Each tool a request lists with defer_loading, as request<TAB>path: the host sends such a tool by name, and its
      # definition reaches the model only once a tool search loads it.
      DEFERRED = <<~'JQ'
        (input_filename | split("/") | last) as $request
        | (.tools // []) | to_entries[] | select(.value.defer_loading == true)
        | "\($request)\ttools.\(.key)"
      JQ

      # Each request's count of tools and of messages, how its last message ends, and its thread role, as
      # request<TAB>tools<TAB>messages<TAB>ending<TAB>thread. The ending is tool_result when it holds a block of that
      # type, text when it is a user or system message holding none, and other for anything else, a request with no
      # messages among them. The thread role is continues when its thread object names a previous_message_id, starts
      # when it names none, and none without a thread object; only the id's presence is read.
      SHAPES = <<~'JQ'
        (input_filename | split("/") | last) as $request
        | ((.messages // []) | last) as $last
        | (try (if ($last.content | type) == "array" and any($last.content[]; (.type? // null) == "tool_result")
                then "tool_result" elif $last.role == "user" or $last.role == "system" then "text" else "other" end)
           catch "other") as $ending
        | (if (.thread | type) != "object" then "none" elif .thread.previous_message_id != null then "continues"
           else "starts" end) as $thread
        | "\($request)\t\((.tools // []) | length)\t\((.messages // []) | length)\t\($ending)\t\($thread)"
      JQ

      # DEFERRED, printing nothing, so a file it stops at fails it. It stands for both programs the other reads run:
      # LoggedRequestMatches::DECODE reads any whole JSON through, so a file it stops at DEFERRED stops at too, and
      # probing with it alone spares decoding every string of every request twice.
      PROBE = "(#{DEFERRED}) | empty".freeze #: String

      # Reads which request files the scan can read through once, here, so every read of this scan leaves the same ones
      # out. That runs jq as the scan is built, which is fine as a command builds one scan per run.
      # only names the request files to read, by name, when the folder holds other sessions' too; every one when nil.
      #: (String, ?only: Array[String]?) -> void
      def initialize(requests, only: nil)
        @requests = requests
        @only = only
        @unreadable = unreadable_files.freeze #: Array[Hash[String, String]]
        freeze
      end

      # Each request file, by name, with the session_id, query_source, timestamp and response file its index line
      # gives, each nil when the response failed and the host wrote it no line; such a request also gives written_at,
      # when its file was last written, in UTC, its only time.
      #: () -> Array[Hash[String, String?]]
      def requests
        lines = index_lines
        request_files.map do |name|
          line = lines[name]
          next { "file" => name, **line } if line

          { "file" => name, **INDEXED.to_h { [it, nil] }, "written_at" => written_at(name) }
        end
      end

      # The request file name here, parsed, as the host sent it.
      #: (String) -> untyped
      def body(name) = JSON.parse(File.read(File.join(@requests, name)))

      # The response file name here, parsed, or nil where the host wrote none by that name.
      #: (String) -> untyped
      def response(name)
        path = File.join(@requests, File.basename(name))
        JSON.parse(File.read(path)) if File.file?(path)
      end

      # Each decoded line holding one of patterns, and each request's count of strings. Each pattern is one line; an
      # empty one is left out, since rg would match every line by it.
      #: (Array[String]) -> LoggedRequestMatches
      def matches(patterns)
        patterns = patterns.reject(&:empty?)
        files = readable_files
        return LoggedRequestMatches.new(found: [], leaves: {}, whole: true) if files.empty? || patterns.empty?

        LoggedRequestMatches.run(@requests, files, patterns)
      end

      # Each request file the scan cannot read through, by its request and its reason: not_whole_json for one that is
      # not whole JSON, such as one a host left truncated, and not_decoded for whole JSON a read stops at, such as a
      # list. jq stops at such a file, so the other reads leave these out rather than read it in part.
      #: Array[Hash[String, String]]
      attr_reader :unreadable

      # Each tool a request defers loading, as [request, path].
      #: () -> Array[[String, String]]
      def deferred_tools
        files = readable_files
        return [] if files.empty?

        listed = IO.popen(["jq", "-r", DEFERRED, *files], chdir: @requests, &:read)
        listed.to_s.lines.map do |line|
          request, path = line.chomp.split("\t", 2)
          [request.to_s, path.to_s]
        end
      end

      # The shape of each request it reads through, by request.
      #: () -> Hash[String, RequestShape]
      def request_shapes
        files = readable_files
        return {} if files.empty?

        listed = IO.popen(["jq", "-r", SHAPES, *files], chdir: @requests, &:read)
        listed.to_s.lines.to_h do |line|
          request, tools, messages, ending, thread = line.chomp.split("\t", 5)
          [request.to_s, RequestShape.new(tools: Integer(tools), messages: Integer(messages), ending: ending.to_s,
                                          thread: thread.to_s)]
        end
      end

      private

      # When request file name was last written, in UTC to the millisecond.
      #: (String) -> String
      def written_at(name) = File.mtime(File.join(@requests, name)).utc.iso8601(3)

      #: () -> Array[String]
      def request_files
        found = Dir.exist?(@requests) ? Dir.glob(REQUEST, base: @requests).sort : []
        @only ? found & @only : found
      end

      # One jq run probes every request file, and each is probed alone only when that run fails. The reason is a fixed
      # code, never jq's message, which can quote a value from the request.
      #: () -> Array[Hash[String, String]]
      def unreadable_files
        files = request_files
        return [] if files.empty? || runs?(PROBE, files)

        files.reject { runs?(PROBE, [it]) }
             .map { { "request" => it, "reason" => runs?("empty", [it]) ? "not_decoded" : "not_whole_json" } }
      end

      #: () -> Array[String]
      def readable_files = request_files - @unreadable.map { it.fetch("request") }

      # Whether jq runs program, which prints nothing, through every one of files. jq's exit status tells only whether
      # the last file failed, so an error it printed for any other file fails it too; its words are never kept.
      #: (String, Array[String]) -> bool
      def runs?(program, files)
        printed = IO.popen(["jq", program, *files], chdir: @requests, err: %i[child out], &:read)
        Process.last_status&.success? == true && printed.to_s.empty?
      end

      # The query_source and timestamp of each request the index names, by its file name.
      #: () -> Hash[String, Hash[String, String?]]
      def index_lines
        index = File.join(@requests, INDEX)
        return {} unless File.file?(index)

        File.foreach(index).filter_map do |line|
          entry = JSON.parse(line)
          [File.basename(entry.fetch("request_file")), indexed(entry)] if entry.is_a?(Hash)
        rescue JSON::ParserError, KeyError, TypeError
          nil
        end.to_h
      end

      # What requests gives of entry, an index line: the response file by its name, as it is here.
      #: (Hash[String, untyped]) -> Hash[String, String?]
      def indexed(entry)
        response = entry["response_file"]
        named = response.is_a?(String) ? File.basename(response) : nil
        INDEXED.to_h { [it, entry[it]] }.merge("response_file" => named)
      end
    end
  end
end
