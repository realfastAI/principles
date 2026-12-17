# typed: strict
# frozen_string_literal: true

require "rubygems"
require_relative "../data/claude_code_home"
require_relative "plugin_name"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Claude Code's records of a plugin's installs that a run in this project may come from: a user install, or one
    # for the project, its main checkout, or a folder holding the one the run started in; only when none of those
    # fits, one for a folder inside the project, whose session may have moved up to the root. Every path is compared
    # by its real path, since a record may be written through a symbolic link.
    class RecordedInstallsHere
      # started_in is the folder the run started in, or nil when it is gone.
      #: (Data::ClaudeCodeHome, project: String, main_checkout: String, ?started_in: String?) -> void
      def initialize(claude_code, project:, main_checkout:, started_in: nil)
        @claude_code = claude_code
        @project = project
        @main_checkout = main_checkout
        @started_in = started_in
        freeze
      end

      # The first install of the plugin named plugin, from any marketplace, whose folder is folder; nil when none is.
      #: (String, String) -> Hash[String, String?]?
      def in_folder(plugin, folder)
        names = (@claude_code.registry&.names || []).select { PluginName.new(it).plugin == plugin }
        first_here(names.flat_map { rows(it) }.select { real(it["install_path"]) == folder })
      end

      # The first install recorded under name, where it is at a version above version; nil where it is not, whatever is
      # recorded after it. The first that applies is the one the host loads, and the one it updates at its scope.
      #: (String, String) -> Hash[String, String?]?
      def newer_first(version, name)
        running = number(version) or return
        row = first_here(rows(name)) or return
        installed = number(row["version"])
        row if installed && installed > running
      end

      private

      # The rows recorded under an install name, each holding it as its name.
      #: (String) -> Array[Hash[String, String?]]
      def rows(name) = (@claude_code.registry&.rows(name) || []).map { it.merge("name" => name) }

      # The first of found that applies here, or else the first for a folder inside the project.
      #: (Array[Hash[String, String?]]) -> Hash[String, String?]?
      def first_here(found) = found.find { applies?(it) } || found.find { inside_the_project?(it) }

      #: (Hash[String, String?]) -> bool
      def applies?(row)
        return true if row["scope"] == "user"

        path = real(row["project_path"]) or return false
        [@project, @main_checkout].include?(path) || within?(@started_in, path)
      end

      #: (Hash[String, String?]) -> bool
      def inside_the_project?(row)
        path = real(row["project_path"])
        within?(path, @project) || within?(path, @main_checkout)
      end

      #: (String?, String) -> bool
      def within?(path, folder) = path == folder || path.to_s.start_with?("#{folder}/")

      #: (String?) -> String?
      def real(path) = path && @claude_code.real_path(path)

      #: (String?) -> Gem::Version?
      def number(version) = version && Gem::Version.correct?(version) ? Gem::Version.new(version) : nil
    end
  end
end
