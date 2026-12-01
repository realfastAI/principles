# typed: strict
# frozen_string_literal: true

require "time"
require_relative "invocation"
require_relative "prompts"
require_relative "shell_word"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # What turning request logging on or off did.
    class RequestLoggingResult
      RELAUNCH = "A host started with the launch file keeps capturing until you relaunch it; the logged requests " \
                 "already captured stay in .principles/request-logging/requests/, which git ignores."
      NEVER_ON = "Request logging was never turned on here, so there is nothing to stop."

      #: (Invocation) -> void
      def initialize(invocation)
        @invocation = invocation
        freeze
      end

      # launch_line starts the host with the launch file for that launch only: a printed line, never an alias, since
      # an alias would capture in every project the user starts the host in; resume_line is the same line resuming a
      # conversation, since a fresh launch starts a new one. explain_to_user is what the agent tells
      # the user before that relaunch: what is logged, who can read it, its cost and how to stop it.
      #: (wrote: Array[String], launch_file: String) -> Hash[String, untyped]
      def turned_on(wrote:, launch_file:)
        launch = "claude --settings #{ShellWord.new(launch_file)}"
        { "status" => "request_logging_on", "wrote" => wrote, "launch_line" => launch,
          "resume_line" => "#{launch} --resume",
          "explain_to_user" => Prompts.text("read-what-reached-the-context/explain-request-logging-to-the-user"),
          "next_action" => "Give the user launch_line to start Claude Code with; capture starts only on that " \
                           "launch, so relaunch the host with it. Each logged request holds the session's whole " \
                           "working context, the files read and every tool result, in a folder git ignores. The " \
                           "launch file sets every telemetry exporter to none for that launch, overriding an " \
                           "exporter the user set up. Turning request logging off deletes no logged request: " \
                           "#{@invocation.in_project("turn-off-request-logging")}" }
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

      # newest names facts for the agent to judge whether capture is running; it never says a session is capturing.
      #: (sessions: Array[Hash[String, untyped]], orphan_requests: Hash[String, Integer],
      #|  newest_request_written_at: Time?, newest_session_id: String?, folders: Hash[String, untyped])
      #|   -> Hash[String, untyped]
      def shown(sessions:, orphan_requests:, newest_request_written_at:, newest_session_id:, folders:)
        { "status" => "logged_requests_shown", "folders" => folders, "sessions" => sessions,
          "orphan_requests" => orphan_requests,
          "newest" => { "request_written_at" => newest_request_written_at&.utc&.iso8601,
                        "session_id" => newest_session_id },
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

      #: (wrote: Array[String]) -> Hash[String, untyped]
      def turned_off(wrote:)
        { "status" => "request_logging_off", "wrote" => wrote,
          "next_action" => wrote.empty? ? NEVER_ON : RELAUNCH }
      end
    end
  end
end
