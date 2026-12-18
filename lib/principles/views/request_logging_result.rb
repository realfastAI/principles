# typed: strict
# frozen_string_literal: true

require_relative "invocation"
require_relative "prompts"
require_relative "request_log_size"
require_relative "shell_word"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # What turning request logging on or off did.
    class RequestLoggingResult
      RELAUNCH = "A host started with the launch file keeps capturing until you relaunch it; the logged requests " \
                 "already captured stay in .principles/request-logging/requests/, which git ignores."
      LIMIT_OFF = "The log's size limit was taken off; turning request logging on again sets none while the log " \
                  "holds requests, unless you give --max-gb."
      NEVER_ON = "Request logging was never turned on here, so there is nothing to stop."

      #: (Invocation) -> void
      def initialize(invocation)
        @invocation = invocation
        freeze
      end

      # launch_line starts the host with the launch file for that launch only: a printed line, never an alias, since
      # an alias would capture in every project the user starts the host in; resume_line is the same line resuming a
      # conversation, since a fresh launch starts a new one. explain_to_user is what the agent tells
      # the user before that relaunch: what is logged, who can read it, its cost and how to stop it. size is the
      # log's size and its limit.
      # relaunch says whether the launch file was written, so a host must be relaunched with it.
      #: (wrote: Array[String], launch_file: String, size: Hash[Symbol, untyped], ?relaunch: bool)
      #|   -> Hash[String, untyped]
      def turned_on(wrote:, launch_file:, size:, relaunch: true)
        launch = "claude --settings #{ShellWord.new(launch_file)}"
        { "status" => "request_logging_on", "wrote" => wrote, "launch_line" => launch,
          "resume_line" => "#{launch} --resume", "size_limit" => size_limit(size),
          "explain_to_user" => Prompts.text("read-what-reached-the-context/explain-request-logging-to-the-user"),
          "next_action" => relaunch_with_the_line(relaunch) }
      end

      # to_add is the env entries for the user to add to settings_file; explain_to_user is what the agent tells the
      # user, whose consent it gets before they make the edit.
      #: (wrote: Array[String], settings_file: String, to_add: Hash[String, String], settings_unreadable: bool,
      #|  pruned: Hash[String, Integer]) -> Hash[String, untyped]
      def turned_on_for_user(wrote:, settings_file:, to_add:, settings_unreadable:, pruned:)
        { "status" => "request_logging_on_for_user", "settings_file" => settings_file, "add_to_env" => to_add,
          "pruned" => pruned, "wrote" => wrote,
          "explain_to_user" => Prompts.text("read-what-reached-the-context/explain-user-request-logging-to-the-user"),
          "next_action" => "Give the user explain_to_user and ask whether they agree. Only once they do, have them " \
                           "add add_to_env to the env of settings_file; this tool never writes that file. " \
                           "#{exporters_left_out(settings_unreadable)} Each host they start after the edit logs " \
                           "every request; one already running does not until it is relaunched." }
      end

      # What add_to_env leaves out of the exporter entries, and what it cannot know.
      #: (bool) -> String
      def exporters_left_out(settings_unreadable)
        known = if settings_unreadable
                  "settings_file could not be read, so add_to_env holds every exporter entry: ask the user which " \
                    "they set there for telemetry of their own, and skip those."
                else
                  "add_to_env leaves out each exporter settings_file already sets."
                end
        "#{known} An exporter set in the shell or a project's settings is not read here, so ask the user whether " \
          "they set one there, and skip that entry if so."
      end

      # captured is what the host captured, as CapturedSessions gives it; it never says a session is capturing. size
      # is the project's own log's size and its limit.
      #: (Hash[String, untyped], folders: Hash[String, untyped], size: Hash[Symbol, untyped]) -> Hash[String, untyped]
      def shown(captured, folders:, size:)
        { "status" => "logged_requests_shown", "folders" => folders, "size_limit" => size_limit(size), **captured,
          "wrote" => [] }
      end

      # pruned counts the sessions no project registered whose requests were removed from the user-level folder, and
      # their files and bytes; it never names them, since they are other projects' sessions.
      #: (removed: Array[String], pruned: Hash[String, Integer]) -> Hash[String, untyped]
      def removed(removed:, pruned:)
        { "status" => "logged_requests_removed", "removed" => removed, "pruned" => pruned, "wrote" => [] }
      end

      # own is the entry that is request logging's alone, shared those the user may have set for telemetry of their
      # own; pruned counts the sessions no project registered whose requests were removed, as removed gives it.
      #: (settings_file: String, own: Hash[String, String], shared: Array[String], pruned: Hash[String, Integer])
      #|   -> Hash[String, untyped]
      def turned_off_for_user(settings_file:, own:, shared:, pruned:)
        { "status" => "request_logging_off_for_user", "settings_file" => settings_file, "remove_from_env" => own,
          "remove_if_added_for_this" => shared, "pruned" => pruned, "wrote" => [],
          "next_action" => "Ask the user whether they set any of remove_if_added_for_this for telemetry of their " \
                           "own; then have them remove remove_from_env, and each of the rest they added for " \
                           "request logging, from the env of settings_file. This tool never writes that file. " \
                           "Every host started since they were added keeps capturing until it is relaunched. " \
                           "Requests already captured stay in the user-level folder until each project's " \
                           "remove-logged-requests removes them." }
      end

      # removed is the size limit's file, when the log had a limit.
      #: (wrote: Array[String], removed: Array[String]) -> Hash[String, untyped]
      def turned_off(wrote:, removed:)
        { "status" => "request_logging_off", "wrote" => wrote, "removed" => removed,
          "next_action" => [wrote.empty? ? NEVER_ON : RELAUNCH, *(LIMIT_OFF if removed.any?)].join(" ") }
      end

      private

      # What turning request logging on asks the agent to do next: have the user relaunch with the launch line, unless
      # relaunch is false, the launch file holding already what it would have been given.
      #: (bool) -> String
      def relaunch_with_the_line(relaunch)
        return unchanged unless relaunch

        "Give the user launch_line to start Claude Code with; capture starts only on that launch, so " \
          "relaunch the host with it. Each logged request holds the session's whole working context, the files " \
          "read and every tool result, in a folder git ignores. The launch file sets every telemetry exporter to " \
          "none for that launch, overriding an exporter the user set up. Turning request logging off " \
          "deletes no logged request: " \
          "#{@invocation.in_project("turn-off-request-logging")}"
      end

      # What to do when the launch file is left as it was: relaunch only a host started without launch_line, which the
      # person checks with the --short line, since whether this host was started with it is not known here.
      #: () -> String
      def unchanged
        "The launch file is unchanged. If this host was started with launch_line, it logs already; if not, relaunch " \
          "it with launch_line. #{@invocation.in_project("show-logged-requests", options: ["--short"])} says which. " \
          "Tell the user the log's size and limit, and what a session start will remove, as size_limit says."
      end

      #: (Hash[Symbol, untyped]) -> Hash[String, untyped]
      def size_limit(size)
        limiting = @invocation.in_project("turn-on-request-logging", usage: "--max-gb N")
        RequestLogSize.new(max_bytes: size.fetch(:max_bytes), log_bytes: size.fetch(:log_bytes),
                           excess_bytes: size.fetch(:excess_bytes), unreadable: size.fetch(:unreadable), limiting:).to_h
      end
    end
  end
end
