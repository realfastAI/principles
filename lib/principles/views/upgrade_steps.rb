# typed: strict
# frozen_string_literal: true

require_relative "../prose_list"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # The steps that upgrade a teammate's copy of principles, printed beside each line saying a write would lock older
    # copies out. The agent that reads them runs a new copy, and the teammates on older ones never see the refusal, so
    # they are written to the teammate, for the agent to pass on as they stand in a pull request, commit or chat post:
    # each copy of the plugin installed for this project by its id and the scopes its records give it, as facts of
    # the project, and no path from this machine. With none, the marketplace and scope stay placeholders to fill. They
    # open on the release that first reads the raised file, so an agent whose copy reads it knows they are not for it.
    class UpgradeSteps
      # release is the first that reads the file once raised; copies are those of the plugin installed for this
      # project, each with its install name, its marketplace and its scopes.
      #: (String, ?Array[{ name: String, marketplace: String, scopes: Array[String] }]) -> void
      def initialize(release, copies = [])
        @release = release
        @copies = copies
        freeze
      end

      #: () -> Hash[String, String]
      def to_h
        plugin = @copies.empty? ? [unknown] : @copies.map { known(it) }
        lead = "Copies of principles older than #{@release} must upgrade to work with this file once it is raised:"
        steps = [lead, *plugin, "With the gem, run `gem update principles`."]
        { "upgrade_steps" => steps.join(" ") }
      end

      private

      #: () -> String
      def unknown
        "With the Claude Code plugin, run `claude plugin marketplace update MARKETPLACE`, then `claude plugin update " \
          "principles@MARKETPLACE --scope SCOPE`, giving the marketplace and scope `claude plugin list` shows for " \
          "principles, then restart Claude Code."
      end

      #: ({ name: String, marketplace: String, scopes: Array[String] }) -> String
      def known(copy)
        name, marketplace, scopes = copy.values_at(:name, :marketplace, :scopes)
        updates = scopes.map { "`claude plugin update #{name} --scope #{it}`" }
        "With the Claude Code plugin #{name}, run `claude plugin marketplace update #{marketplace}`, then " \
          "#{ProseList.new(updates, conjunction: "or")}, then restart Claude Code; it is installed for this project " \
          "at #{ProseList.new(scopes)} scope, so give your own scope if it differs."
      end
    end
  end
end
