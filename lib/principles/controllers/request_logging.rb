# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../views/request_logging_result"
require_relative "../views/logged_requests_line"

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
        unless options["for_user"]
          wrote = logging.turn_on(max_gb: options["max_gb"])
          return result.turned_on(wrote:, launch_file: logging.launch_file, size: logging.size.facts,
                                  relaunch: logging.launch_file_written?(wrote))
        end

        entries = @project.user_settings_entries
        result.turned_on_for_user(wrote: logging.make_user_folder, settings_file: entries.settings_file,
                                  to_add: entries.to_add, settings_unreadable: entries.settings_unreadable?,
                                  pruned: logging.prune_unregistered.to_h)
      end

      #: (Models::RequestLogging, Views::RequestLoggingResult, Hash[String, untyped]) -> Hash[String, untyped]
      def turned_off(logging, result, options)
        return result.turned_off(**logging.turn_off) unless options["for_user"]

        entries = @project.user_settings_entries
        result.turned_off_for_user(settings_file: entries.settings_file, own: entries.own,
                                   shared: Models::UserSettingsEntries::TELEMETRY_AND_EXPORTERS,
                                   pruned: logging.prune_unregistered.to_h)
      end

      #: (Models::RequestLogging, Views::RequestLoggingResult, Hash[String, untyped])
      #|   -> (Hash[String, untyped] | Views::Lines)
      def shown(logging, result, options)
        return short(logging).printed if options["short"]

        result.shown(logging.captured.to_h, folders: logging.folders, size: logging.size.facts)
      end

      # The one line --short prints: what is read of this session's logging, read from the project's root, when the
      # requests kept were written, how many are gone and the log's size, with no session listed.
      #: (Models::RequestLogging) -> Views::LoggedRequestsLine
      def short(logging)
        captured = logging.captured
        state = logging.session_state(cwd: @project.root, user_settings: user_settings_log?) { @tool.host_ancestry }
        written = captured.written_span
        Views::LoggedRequestsLine.new(state:, written:, gone: captured.countable_removed, size: logging.size.facts,
                                      newest_age: written && (Time.now - written.last).to_i)
      end

      # Whether the user's own settings name request logging's entry, so every session they start is logged; not so
      # while they cannot be read, since then nothing is known.
      #: () -> bool
      def user_settings_log?
        entries = @project.user_settings_entries
        !entries.settings_unreadable? && entries.log_every_session?
      end

      #: (Models::RequestLogging, Views::RequestLoggingResult, Hash[String, untyped]) -> Hash[String, untyped]
      def removed(logging, result, options)
        removed = logging.remove(keep_sessions: options["keep_sessions"])
        result.removed(removed: removed, pruned: logging.prune_unregistered.to_h)
      end
    end
  end
end
