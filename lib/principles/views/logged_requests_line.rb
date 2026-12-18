# typed: strict
# frozen_string_literal: true

require_relative "problem_lines"
require_relative "request_log_size"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # show-logged-requests --short: one line saying what is read of this session's logging, when the requests kept
    # were written, how many are gone and how much the log holds, so checking that the log is alive needs no script.
    class LoggedRequestsLine
      # What each state of this session's logging says, as SessionLaunch reads it, and :user_settings while the
      # user's own settings log every session. None says more than the launch file and the host's command line show.
      STATES = {
        logged: "This session is logged: its host was started with the launch file.",
        user_settings: "This session is logged, through the user's own settings.",
        unlogged: "This session is not logged: its host was started without the launch file.",
        unknown: "Whether this session is logged is unknown: the process list cannot be read, as in a command " \
                 "sandbox, which hides other processes",
        off: "Request logging is off here."
      }.freeze #: Hash[Symbol, String]

      # written is when the oldest and newest requests kept were written, nil while none is; gone how many the index
      # names whose files are gone, nil while there is no index to count them from; size the log's size and limit;
      # newest_age how many seconds ago the newest request kept was written, nil while none is.
      #: (state: Symbol, written: [Time, Time]?, gone: Integer?, size: Hash[Symbol, untyped], ?newest_age: Integer?)
      #|   -> void
      def initialize(state:, written:, gone:, size:, newest_age: nil)
        @state = state
        @newest_age = newest_age
        @written = written
        @gone = gone
        @size = size
        freeze
      end

      #: () -> Lines
      def printed
        Lines.new(stdout: "#{state} #{[kept, *gone, holds].join("; ")}.\n", stderr: "", status: 0)
      end

      # Units an age is worded in, each with its seconds, used from twice its size, largest first.
      AGE_UNITS = { "days" => 86_400, "hours" => 3600, "minutes" => 60 }.freeze #: Hash[String, Integer]

      private

      # The sentence on this session's logging. Where it is unknown, it says why, and when the newest request kept was
      # written, which shows the log is alive but never that this session writes to it, and where it can be told.
      #: () -> String
      def state
        said = STATES.fetch(@state)
        return said unless @state == :unknown

        age = @newest_age
        newest = "; the newest request kept was written #{ago(age)} ago" if age
        "#{said}#{newest || ""}, and running this outside a sandbox can tell."
      end

      # seconds as a person reads an age, in the largest unit it holds twice: 10 minutes, 3 hours or 45 seconds; 0
      # seconds for one after now, as a file stamped ahead of this clock gives.
      #: (Integer) -> String
      def ago(age)
        seconds = age.clamp(0..)
        unit, size = AGE_UNITS.find { |_, each| seconds >= each * 2 }
        unit && size ? "#{seconds / size} #{unit}" : "#{seconds} seconds"
      end

      # What is kept; with neither a request nor the host's index, as before a first logged session, that none is
      # logged, since there is then nothing gone to count.
      #: () -> String
      def kept
        oldest, newest = @written
        return "No request is logged: none is kept, and the host's index names none" if none_logged?
        return "No request is kept" unless oldest && newest

        "The requests kept were written from #{oldest.utc.iso8601} to #{newest.utc.iso8601}"
      end

      # How many are gone, said while any is, or while none is kept, so none kept never reads as none logged; nothing
      # while there is neither a request nor an index, as kept says.
      #: () -> Array[String]
      def gone
        count = @gone
        return [] if none_logged?
        return ["how many are gone is unknown, as the host's index names none"] if count.nil?
        return [] if count.zero? && @written

        ["#{count} #{count == 1 ? "request is" : "requests are"} gone"]
      end

      # Whether neither a request nor the host's index is kept, as before a first logged session.
      #: () -> bool
      def none_logged? = @written.nil? && @gone.nil?

      #: () -> String
      def holds
        held = RequestLogSize.words(@size.fetch(:log_bytes))
        limit = @size[:max_bytes]
        if @size[:unreadable]
          return "the log holds #{held}, and #{RequestLogSize::FILE}, its size limit, cannot be read, so no request " \
                 "is deleted for size until it can"
        end
        return "the log holds #{held}, with no size limit" unless limit

        "the log holds #{held} of its #{RequestLogSize.words(limit)} limit"
      end
    end
  end
end
