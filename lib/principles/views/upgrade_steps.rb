# typed: strict
# frozen_string_literal: true

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # The steps that upgrade a teammate's copy of principles, printed beside each line saying a write would lock older
    # copies out. The agent that reads them runs a new copy, and the teammates on older ones never see the refusal, so
    # they are written to the teammate, for the agent to pass on as they stand in a pull request, commit or chat post:
    # the install of the plugin running here by its id and the scope its record gives it, as facts of the project,
    # and no path from this machine. With none, the marketplace and scope stay placeholders to fill. They
    # open on the release that first reads the raised file, so an agent whose copy reads it knows they are not for it.
    class UpgradeSteps
      # release is the first that reads the file once raised; install is the one this run comes from, by its install
      # name, its marketplace and its scope, or nil when it is not known.
      #: (String, ?{ name: String, marketplace: String, scope: String }?) -> void
      def initialize(release, install = nil)
        @release = release
        @install = install
        freeze
      end

      #: () -> Hash[String, String]
      def to_h
        lead = "Copies of principles older than #{@release} must upgrade to work with this file once it is raised:"
        plugin = @install ? known(@install) : unknown
        { "upgrade_steps" => "#{lead} #{plugin} With the gem, run `gem update principles`." }
      end

      private

      #: () -> String
      def unknown
        "With the Claude Code plugin, run `claude plugin marketplace update MARKETPLACE`, then `claude plugin update " \
          "principles@MARKETPLACE --scope SCOPE`, giving the marketplace and scope `claude plugin list` shows for " \
          "principles, then type `/reload-plugins` in Claude Code."
      end

      #: ({ name: String, marketplace: String, scope: String }) -> String
      def known(install)
        name, marketplace, scope = install.values_at(:name, :marketplace, :scope)
        "With the Claude Code plugin #{name}, run `claude plugin marketplace update #{marketplace}`, then " \
          "`claude plugin update #{name} --scope #{scope}`, then type `/reload-plugins` in Claude Code; it is " \
          "installed for this project at #{scope} scope, so give your own scope if it differs."
      end
    end
  end
end
