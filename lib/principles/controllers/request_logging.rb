# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../views/request_logging_result"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # The switch for request logging, each request the host sends written under .principles/request-logging/,
    # and the read of what was captured there.
    class RequestLogging < Command
      # Each command, by the private method that runs it.
      COMMANDS = { "turn-on-request-logging" => :turned_on,
                   "turn-off-request-logging" => :turned_off,
                   "show-logged-requests" => :shown,
                   "remove-logged-requests" => :removed }.freeze #: Hash[String, Symbol]

      #: (String, String?, Hash[String, untyped]) -> untyped
      def call(command, _id, options)
        naming_the_executable do
          operation = COMMANDS[command] or unknown(command)
          send(operation, @project.request_logging, Views::RequestLoggingResult.new(invocation), options)
        end
      end

      private

      #: (Models::RequestLogging, Views::RequestLoggingResult, Hash[String, untyped]) -> Hash[String, untyped]
      def turned_on(logging, result, options)
        return result.turned_on(wrote: logging.turn_on, launch_file: logging.launch_file) unless options["for_user"]

        entries = @project.user_settings_entries
        result.turned_on_for_user(wrote: logging.make_user_folder, settings_file: entries.settings_file,
                                  to_add: entries.to_add, settings_unreadable: entries.settings_unreadable?,
                                  pruned: logging.prune_unregistered.to_h)
      end

      #: (Models::RequestLogging, Views::RequestLoggingResult, Hash[String, untyped]) -> Hash[String, untyped]
      def turned_off(logging, result, options)
        return result.turned_off(wrote: logging.turn_off) unless options["for_user"]

        entries = @project.user_settings_entries
        result.turned_off_for_user(settings_file: entries.settings_file, own: entries.own,
                                   shared: Models::UserSettingsEntries::TELEMETRY_AND_EXPORTERS,
                                   pruned: logging.prune_unregistered.to_h)
      end

      #: (Models::RequestLogging, Views::RequestLoggingResult, Hash[String, untyped]) -> Hash[String, untyped]
      def shown(logging, result, _options)
        captured = logging.captured
        result.shown(sessions: captured.sessions.map(&:to_h), orphan_requests: captured.orphans.to_h,
                     newest_request_written_at: captured.newest_request_written_at,
                     newest_session_id: captured.newest_session_id, folders: logging.folders)
      end

      #: (Models::RequestLogging, Views::RequestLoggingResult, Hash[String, untyped]) -> Hash[String, untyped]
      def removed(logging, result, options)
        removed = logging.remove(keep_sessions: options["keep_sessions"])
        result.removed(removed: removed, pruned: logging.prune_unregistered.to_h)
      end
    end
  end
end
