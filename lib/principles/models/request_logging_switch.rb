# typed: strict
# frozen_string_literal: true

require_relative "../data/request_logging_folder"
require_relative "request_logging_guard"
require_relative "request_log_size"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Turns request logging on and off for the project, through the launch file the host is started with.
    class RequestLoggingSwitch
      FOLDER = Data::RequestLoggingFolder
      IGNORE_EVERYTHING = "*\n"

      #: (Data::RequestLoggingFolder, RequestLoggingGuard, RequestLogSize) -> void
      def initialize(folder, guard, size)
        @folder = folder
        @guard = guard
        @size = size
        freeze
      end

      # Writes the .gitignore that has git ignore the folder, and once git confirms it does, the launch file that
      # switches capture on and the log's size limit, as RequestLogSize keeps the requested one, and gives the paths
      # it wrote; when git does not ignore it, removes what it wrote and refuses.
      #: (RequestedSizeLimit) -> Array[String]
      def turn_on(requested)
        created = !@folder.exist?
        written = @folder.files.include?(FOLDER::IGNORE) ? [] : [FOLDER::IGNORE]
        written.each { |name| @folder.write(name, IGNORE_EVERYTHING) }
        @guard.refuse_unignored(written, created)
        launch = capturing_already? ? [] : [FOLDER::SETTINGS]
        @folder.write_settings("env" => capturing) unless launch.empty?
        [*written, *launch, *@size.limit_to(requested)].map { |name| @folder.relative(name) }
      end

      # The launch file, by its absolute path, as the host is started with it.
      #: () -> String
      def launch_file = @folder.absolute(FOLDER::SETTINGS)

      # Takes the log's size limit off, so no request is removed while none replaces it, then empties the launch file's
      # env, so a launch with it captures nothing. Gives the paths it wrote, none where request logging was never
      # turned on, and removed. Every logged request stays.
      #: () -> { wrote: Array[String], removed: Array[String] }
      def turn_off
        @guard.refuse_while_unguarded
        removed = @size.take_limit_off.map { |name| @folder.relative(name) }
        { wrote: empty_launch_file, removed: removed }
      end

      private

      # Whether the launch file holds already what turning on writes, so it is left as it is: a session may be refused
      # writing the file it was started with, and a host started with it logs already.
      #: () -> bool
      def capturing_already? = @folder.holds_text?(FOLDER::SETTINGS, FOLDER.settings_text("env" => capturing))

      #: () -> Array[String]
      def empty_launch_file
        return [] unless @folder.holds?(FOLDER::SETTINGS)

        @folder.write_settings("env" => {})
        [@folder.relative(FOLDER::SETTINGS)]
      end

      # What has the host write each request's body to the folder: telemetry on, so it logs request bodies, with no
      # exporter, so nothing leaves the machine.
      #: () -> Hash[String, String]
      def capturing
        { "CLAUDE_CODE_ENABLE_TELEMETRY" => "1", "OTEL_METRICS_EXPORTER" => "none", "OTEL_LOGS_EXPORTER" => "none",
          "OTEL_TRACES_EXPORTER" => "none", "OTEL_LOG_RAW_API_BODIES" => "file:#{@folder.absolute(FOLDER::REQUESTS)}" }
      end
    end
  end
end
