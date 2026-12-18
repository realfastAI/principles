# typed: strict
# frozen_string_literal: true

require "time"
require_relative "../data/request_logging_folder"
require_relative "request_time"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # What the host captured under requests/, read from its files and its index: each session's requests, files and
    # bytes, and the request files no index line names, whose cause is the agent's to judge.
    class CapturedSessions
      # Files counted, and their bytes.
      class Tally
        #: Integer
        attr_reader :files, :bytes

        #: (files: Integer, bytes: Integer) -> void
        def initialize(files:, bytes:)
          @files = files
          @bytes = bytes
          freeze
        end

        #: () -> Hash[String, Integer]
        def to_h = { "files" => @files, "bytes" => @bytes }
      end

      # One session's tally: its requests, those kept, the files they and their responses fill and those files' bytes,
      # and when its first and last requests were sent, in UTC, from its index lines' timestamps that are times.
      class Session
        #: String
        attr_reader :session_id
        #: Integer
        attr_reader :requests, :kept
        #: Tally
        attr_reader :tally

        # requests is how many its index lines name, and how many of those have their request file still there;
        # sent_at is when each was sent, as its index lines give it.
        #: (String, [Integer, Integer], Tally, Array[RequestTime]) -> void
        def initialize(session_id, requests, tally, sent_at)
          @session_id = session_id
          @requests = requests.first #: Integer
          @kept = requests.last #: Integer
          @tally = tally
          @sent_at = sent_at.select(&:utc).sort.freeze #: Array[RequestTime]
          freeze
        end

        # When its first request was sent; none, sorting last, when no line of it gives a time.
        #: () -> RequestTime
        def first_sent = @sent_at.first || RequestTime.new(nil)

        #: () -> Hash[String, untyped]
        def to_h
          { "session_id" => @session_id, "requests" => @requests, "requests_kept" => @kept, **@tally.to_h,
            "first_request_at" => @sent_at.first&.utc, "last_request_at" => @sent_at.last&.utc }
        end
      end

      #: (Array[Data::CapturedRequests::CapturedFile], Array[Data::CapturedRequests::IndexLine]) -> void
      def initialize(files, index_lines)
        @files = files.to_h { |file| [file.name, file] } #: Hash[String, Data::CapturedRequests::CapturedFile]
        @index_lines = index_lines
        freeze
      end

      # Only the sessions session_ids names, with the files their lines name, so no other session's file, and no
      # request no line names, is counted or removed.
      #: (Array[String]) -> CapturedSessions
      def of(session_ids)
        lines = @index_lines.select { |line| session_ids.include?(line.session_id) }
        CapturedSessions.new(lines.flat_map { |line| named_files(line) }.uniq, lines)
      end

      # Each session the index names, once, in the order it first names it.
      #: () -> Array[String]
      def session_ids = @index_lines.map(&:session_id).uniq

      # The files counted here that other does not count.
      #: (CapturedSessions) -> Array[Data::CapturedRequests::CapturedFile]
      def files_apart_from(other) = @files.values.reject { |file| other.file_names.include?(file.name) }

      # The name of each file counted here.
      #: () -> Array[String]
      def file_names = @files.keys

      # Each session the index names, by when its first request was sent, those with no time last in the order the
      # index first names them.
      #: () -> Array[Session]
      def sessions
        named = @index_lines.group_by(&:session_id).map { |session_id, lines| session(session_id, lines) }
        named.each_with_index.sort_by { |session, first| [session.first_sent, first] }.map(&:first)
      end

      # When each session that still holds a request sent its first, in UTC, where its lines give a time. The index
      # keeps the line of each request removed, so a session may be named with none left to show what it loaded.
      #: () -> Array[String]
      def sessions_began
        holding = @index_lines.select { |line| @files.key?(base_name(line.request_file)) }.map(&:session_id).uniq
        sessions.select { |session| holding.include?(session.session_id) }.filter_map { it.first_sent.utc }
      end

      # When the newest captured request was sent, in UTC, among the index lines that give a time; nil when none does.
      # No captured request can hold text committed after it, whichever session sent it.
      #: () -> String?
      def newest_request_sent = @index_lines.map { RequestTime.new(it.timestamp) }.select(&:utc).max&.utc

      # The request files no index line names, counted, and their bytes.
      #: () -> Tally
      def orphans
        unnamed = unnamed_requests
        Tally.new(files: unnamed.size, bytes: unnamed.sum(&:bytes))
      end

      # How many requests the index names whose files are gone, each once: those sent after time, as their lines give
      # it, or every one when nil. No line is ever removed, so this counts every one since deleted but a request that
      # got no successful response, which never had a line.
      #: (?Time?) -> Integer
      def removed_requests(sent_after = nil)
        gone = @index_lines.reject { |line| @files.key?(base_name(line.request_file)) }
        gone = gone.select { |line| RequestTime.new(line.timestamp).after?(sent_after) } if sent_after
        gone.map { |line| base_name(line.request_file) }.uniq.count { |name| name.end_with?(".request.json") }
      end

      # What a read says of the requests removed, those sent after time or every one when nil: how many, and when the
      # oldest kept was written.
      #: (?Time?) -> { count: Integer, oldest_kept: Time? }
      def gone(sent_after = nil)
        { count: removed_requests(sent_after), oldest_kept: oldest_request_written_at }
      end

      # When the oldest request file kept was written, or nil while there is none.
      #: () -> Time?
      def oldest_request_written_at = request_files(nil).map(&:modified_at).min

      # When the newest request file was written, which says whether requests still arrive, or nil before any.
      #: () -> Time?
      def newest_request_written_at = request_files(nil).map(&:modified_at).max

      # The name of each request file written after time.
      #: (Time) -> Array[String]
      def requests_written_after(time) = request_files(time).map(&:name)

      # The request files written after time, or every one when nil, counted, and their bytes.
      #: (?Time?) -> Tally
      def requests_tally(written_after = nil)
        files = request_files(written_after)
        Tally.new(files: files.size, bytes: files.sum(&:bytes))
      end

      # When the oldest and the newest request kept were written, or nil while none is kept.
      #: () -> [Time, Time]?
      def written_span
        oldest = oldest_request_written_at
        newest = newest_request_written_at
        [oldest, newest] if oldest && newest
      end

      # How many requests are gone, as removed_requests counts them, or nil while the host's index names none, since
      # without it they cannot be counted.
      #: () -> Integer?
      def countable_removed = (removed_requests if @index_lines.any?)

      # Whether the host captured no request yet, as before a session is launched with capture on.
      #: () -> bool
      def none? = newest_request_written_at.nil?

      # The session of the index's newest line, by its timestamp, or nil before the index has one. It compares the
      # timestamps as text, which orders them only while the host writes them in one ISO 8601 form, not yet seen on a
      # real launch.
      #: () -> String?
      def newest_session_id = @index_lines.max_by(&:timestamp)&.session_id

      # The names of the files the index names for every session but the newest keep, ranked by each session's
      # newest line, as newest_session_id compares them, leaving every file a kept session also names; then the
      # request files no line names that were written before every kept session's file. With no session kept, every
      # such file stays, since it may belong to a session still running.
      #: (Integer) -> Array[String]
      def older_than_newest(keep)
        ranked = @index_lines.group_by(&:session_id).values.sort_by { |lines| lines.map(&:timestamp).max.to_s }
        kept = ranked.last(keep).flatten
        names(ranked.flatten - kept) - names(kept) + orphans_written_before(kept)
      end

      # What show-logged-requests prints of them: each session, the request files no index line names, how many requests
      # were removed and when the oldest kept was written, and the newest request file's time and index line's session,
      # facts for the agent to judge whether capture is running and what the sessions no longer show.
      #: () -> Hash[String, untyped]
      def to_h
        { "sessions" => sessions.map(&:to_h), "orphan_requests" => orphans.to_h,
          "removed_requests" => removed_requests,
          "oldest" => { "request_written_at" => oldest_request_written_at&.utc&.iso8601 },
          "newest" => { "request_written_at" => newest_request_written_at&.utc&.iso8601,
                        "session_id" => newest_session_id } }
      end

      private

      # Each request file written after time, or every one when nil.
      #: (Time?) -> Array[Data::CapturedRequests::CapturedFile]
      def request_files(time)
        @files.values.select { |file| file.name.end_with?(".request.json") && (time.nil? || file.modified_at > time) }
      end

      # The session session_id names, from its index lines: their count, the files they name and when each was sent.
      #: (String, Array[Data::CapturedRequests::IndexLine]) -> Session
      def session(session_id, lines)
        files = lines.flat_map { |line| named_files(line) }.uniq
        kept = lines.count { |line| @files.key?(base_name(line.request_file)) }
        Session.new(session_id, [lines.size, kept], Tally.new(files: files.size, bytes: files.sum(&:bytes)),
                    lines.map { |line| RequestTime.new(line.timestamp) })
      end

      #: (Array[Data::CapturedRequests::IndexLine]) -> Array[String]
      def orphans_written_before(kept)
        oldest = kept.flat_map { |line| named_files(line) }.map(&:modified_at).min
        return [] unless oldest

        unnamed_requests.select { |file| file.modified_at < oldest }.map(&:name)
      end

      #: () -> Array[Data::CapturedRequests::CapturedFile]
      def unnamed_requests
        indexed = @index_lines.map { |line| base_name(line.request_file) }
        @files.values.select { |file| file.name.end_with?(".request.json") && !indexed.include?(file.name) }
      end

      #: (Array[Data::CapturedRequests::IndexLine]) -> Array[String]
      def names(lines) = lines.flat_map { |line| named_files(line) }.map(&:name).uniq

      #: (String) -> String
      def base_name(path) = path.split("/").last.to_s

      # The files a line names that the folder holds, by name, since the index names them by their full paths.
      #: (Data::CapturedRequests::IndexLine) -> Array[Data::CapturedRequests::CapturedFile]
      def named_files(line)
        [line.request_file, line.response_file].filter_map { |path| @files[base_name(path)] }
      end
    end
  end
end
