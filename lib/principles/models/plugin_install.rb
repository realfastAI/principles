# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The install of a plugin a session in the project loads, as one of its Claude Code registry rows: a local install
    # for the project's own folder, which a user saw a session in a git worktree load; otherwise the first, in the
    # host's order, that is a user install or one for the project's main checkout. A probe found the host chose
    # so: by order, not by a ranking of scopes, and in a worktree by its main checkout's project row, though a session
    # there had written a project row for the worktree's own folder.
    class PluginInstall
      # The row that applies to the project at project, whose main checkout is at main_checkout, or nil when none does.
      #: (Array[Hash[String, String?]], project: String, main_checkout: String) -> PluginInstall?
      def self.applying(rows, project:, main_checkout:) = every_applying(rows, project:, main_checkout:).first

      # Every row that applies to the project at project, whose main checkout is at main_checkout, each once: local
      # installs for the project's own folder first, then the user and main checkout rows in the host's order.
      #: (Array[Hash[String, String?]], project: String, main_checkout: String) -> Array[PluginInstall]
      def self.every_applying(rows, project:, main_checkout:)
        shared = rows.select { it["scope"] == "user" || it["project_path"] == main_checkout }
        own = rows.select { it["scope"] == "local" && it["project_path"] == project } - shared
        (own + shared).uniq.map { new(it) }
      end

      #: (Hash[String, String?]) -> void
      def initialize(row)
        @row = row
        freeze
      end

      # The version the host installed, which it gives for the agent's information only.
      #: () -> String?
      def version = @row["version"]

      # The scope the host installed this copy at, such as user, project or local.
      #: () -> String?
      def scope = @row["scope"]

      # The folder the host installed this copy in.
      #: () -> String?
      def install_path = @row["install_path"]
    end
  end
end
