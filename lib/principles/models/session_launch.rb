# typed: strict
# frozen_string_literal: true

require_relative "../data/request_logging_folder"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # How the host running this session was launched, against the project's launch file: request logging set up here
    # captures a session only when the host was launched with that file, and a plain relaunch or resume drops it
    # silently. Hooks are not given the host's telemetry variables, so the host's command line is the sign, never a
    # logged request.
    class SessionLaunch
      # The env entry that has the host write each request's body.
      LOGS_EACH_REQUEST = "OTEL_LOG_RAW_API_BODIES"

      #: (Data::RequestLoggingFolder) -> void
      def initialize(folder)
        @folder = folder
        @launch_file = folder.absolute(Data::RequestLoggingFolder::SETTINGS) #: String
        freeze
      end

      # Whether the launch file asks the host to log each request; not so while it cannot be read.
      #: () -> bool
      def logs_requests? = @folder.launch_env_keys&.include?(LOGS_EACH_REQUEST) == true

      # Whether the launch file asks the host to log each request, yet no process this run descends from, as the block
      # gives their command lines, was launched with it, so this session is not logged. A relative --settings path is
      # read against cwd, the folder the session started in, taken as the one the host was launched from. Never so
      # while the block gives nil, as where ps is denied, since nothing is known of the launch then. The block runs
      # only once the launch file asks for logging, so a project that never set it up runs no ps.
      #: (cwd: String?) { () -> Array[String]? } -> bool
      def unlogged?(cwd:, &ancestry) = state(cwd:, &ancestry) == :unlogged

      # What is read of this session's logging: :off while the launch file logs no request, so the block is not run;
      # :unknown while the block gives nil; else :logged when a process this run descends from was launched with the
      # launch file, and :unlogged when none was.
      #: (cwd: String?) { () -> Array[String]? } -> Symbol
      def state(cwd:, &ancestry)
        return :off unless logs_requests?

        lines = ancestry.call or return :unknown
        lines.any? { |line| launched_with_launch_file?(line, cwd) } ? :logged : :unlogged
      end

      private

      # Whether command line passes the launch file with --settings, as --settings PATH or --settings=PATH, by its
      # absolute path or one relative to cwd; or names its absolute path, which a path holding a space needs, since ps
      # gives the arguments joined by spaces.
      #: (String, String?) -> bool
      def launched_with_launch_file?(line, cwd)
        return true if line.include?(@launch_file)

        line.scan(/--settings(?:=|\s+)(\S+)/).flatten.any? { absolute(it, cwd) == @launch_file }
      end

      # path as an absolute path, read against cwd when it is relative, with its . and .. segments resolved.
      #: (String, String?) -> String
      def absolute(path, cwd)
        joined = path.start_with?("/") ? path : "#{cwd || ""}/#{path}"
        kept = joined.split("/").each_with_object([]) do |segment, segments|
          next if segment.empty? || segment == "."

          segment == ".." ? segments.pop : segments << segment
        end
        "/#{kept.join("/")}"
      end
    end
  end
end
