# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "member_problems_report"
require_relative "audit"
require_relative "../models/session_start_input"
require_relative "../models/carrier_pages_shown"
require_relative "../views/session_start_report"
require_relative "../views/set_up_offer_line"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # report-at-session-start, which a SessionStart hook runs: what the agent should act on as its session starts,
    # read from the hook's JSON on stdin. It exits 0 whatever it finds, since the host adds the hook's stdout to the
    # context only then, and prints nothing when there is nothing to act on.
    class SessionStartReport < Command
      #: (String, String?, Hash[String, untyped]) -> untyped
      def call(command, _id, options)
        naming_the_executable do
          unknown(command) unless command == "report-at-session-start"

          input = Models::SessionStartInput.new(options["stdin"].to_s)
          printed(input).tap do
            register(input)
            forget_pages(input)
          end
        end
      end

      private

      # Registers the session to the project while request logging is on in the user's own settings, in a project
      # with maps, then prunes every session no project registered, printing nothing of either (022 F4, F8, F11).
      #: (Models::SessionStartInput) -> void
      def register(input)
        logging = @project.request_logging
        logging.register_session(session_id: input.session_id, cwd: input.cwd) unless @principles.ids.empty?
        logging.prune_unregistered
      rescue Error
        nil
      end

      # After a compaction or /clear, the pre-edit ask's markers for the session's main thread, so the next edit of each
      # carrier kind is asked again: the check it showed is no longer in the context.
      #: (Models::SessionStartInput) -> void
      def forget_pages(input)
        session = input.session_id
        return unless session && %w[compact clear].include?(input.source)

        Models::CarrierPagesShown.new(@tool.temp_directory).forget(session)
      end

      # The lines the session starts with, from the hook's input: from the plugin, any other version on PATH, then
      # what list-member-problems reports of the members, then the open findings; none of those in a project with no
      # maps. A refusal is named by its code, with the command that shows its repair, since a hook exiting 1 shows the
      # user an error and gives the agent nothing.
      #: (Models::SessionStartInput) -> Views::Lines
      def printed(input)
        first = Views::SessionStartReport.new(other_version)
        begin
          first.followed_by(@principles.ids.empty? ? [] : reported(input))
        rescue Error => e
          first.refused(e.payload.fetch("code"), invocation.without_project)
        end.printed
      end

      # From the plugin's bin, the line naming another version of principles earlier on PATH, which a bare principles
      # command runs in place of the plugin's; none from the command line, where the copy on PATH is this one. The
      # running version is read only once another copy is found, since in a checkout reading it asks git.
      #: () -> Array[String]
      def other_version
        return [] unless @tool.runs_from.session_start_hook_in_this_session?

        other = @tool.other_on_path or return []
        running = @tool.version
        other.shadows?(running) ? [Views::SessionStartReport.other_version(other.path, other.version, running)] : []
      end

      # Each line the session starts with, at its source: startup, resume, clear or compact.
      #: (Models::SessionStartInput) -> Array[String]
      def reported(input)
        source = input.source
        handed(MemberProblemsReport).session_start_lines(source) + offer_to_set_up(source) +
          handed(Audit).session_start_open_findings(source) + unlogged(input)
      end

      # The line saying that request logging is set up here but this session is not logged, while the user's own
      # settings do not log every session.
      #: (Models::SessionStartInput) -> Array[String]
      def unlogged(input)
        logging = @project.request_logging
        return [] unless logging.session_launch.unlogged?(cwd: input.cwd) { @tool.host_ancestry }
        return [] if @project.user_settings_entries.log_every_session?

        [Views::SessionStartReport.unlogged_session(logging.launch_file, input.session_id)]
      end

      # While principles is not set up, the line asking to offer setup, once a full audit of a principle has completed
      # and shown what a map and an audit give (019 F5).
      #: (String) -> Array[String]
      def offer_to_set_up(source)
        return [] if @principles.set_up?

        audited = @audit_records.readable_of(@principles.ids).count(&:last_completed)
        Views::SetUpOfferLine.new(invocation.without_project).lines(audited, source)
      end
    end
  end
end
