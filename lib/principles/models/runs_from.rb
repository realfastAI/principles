# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Where this run of the tool comes from: the Pi extension when the host it names is pi, else by the executable
    # its printed commands name. The Claude Code plugin's bin/principles is the one entry point that names itself
    # bare, since its folder is on the Bash tool's PATH while the plugin is enabled; a checkout or an installed gem
    # names a Ruby and a path. Only under the plugin, or the Pi extension, does a session-start report run beside
    # CLAUDE.md.
    class RunsFrom
      # The executable the plugin's entry point names itself by.
      PLUGIN_EXECUTABLE = "principles"

      # The host the Pi extension names in PRINCIPLES_HOST for every principles call it makes and the agent's shell.
      PI_HOST = "pi"

      # host is the host this run's environment names, or nil when it names none.
      #: (String, ?host: String?) -> void
      def initialize(executable, host: nil)
        @executable = executable
        @host = host
        freeze
      end

      # Where this run comes from, as a fact the agent reads.
      #: () -> String
      def to_s
        return "pi_extension" if pi?

        plugin? ? "claude_code_plugin" : "command_line"
      end

      # Whether a session-start report runs in the session this run is part of, the plugin's hook or the Pi
      # extension's, which only a run from either shows; it says nothing of any other person's sessions.
      #: () -> bool
      def session_start_hook_in_this_session? = pi? || plugin?

      # Whether the Pi extension runs the reports in this session, which reads no host's hook settings, so no hook
      # entries apply to it.
      #: () -> bool
      def reports_run_by_pi_extension? = pi?

      # Whether this run comes from the Claude Code plugin, and so is one of the copies its registry records.
      #: () -> bool
      def plugin? = @executable == PLUGIN_EXECUTABLE

      private

      # Whether the Pi extension started this run.
      #: () -> bool
      def pi? = @host == PI_HOST
    end
  end
end
