# typed: strict
# frozen_string_literal: true

require "json"
require_relative "../error"
require_relative "../data/project_files"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The line of the project's settings that enables the principles plugin for every session in the project, its
    # enabledPlugins entry, which can be the meta-principle's first member: mapping it writes only .principles/ and
    # edits none of the project's guidance (019 F8). It is a fact about the file, read as Claude Code's project-scope
    # settings shape it; whether the team can install the plugin is not something this tool can see.
    class PluginEnabledInProjectSettings
      # The project-scope settings file a team commits, unlike the local one each user keeps.
      PATH = ".claude/settings.json"

      # The local settings file each user keeps, whose enabledPlugins entry outranks the team's.
      LOCAL_PATH = ".claude/settings.local.json"

      # The plugin's name in an enabledPlugins key, before the marketplace it comes from.
      PLUGIN = "principles"

      # The enabling line in files' project settings, or nil when the file is absent, unreadable or does not enable
      # the plugin.
      #: (Data::ProjectFiles) -> PluginEnabledInProjectSettings?
      def self.read(files)
        return nil unless files.file?(PATH)

        text = files.read_text(PATH)
        key = enabling_key(files.parse_json(text, PATH)) or return nil
        line = text[/#{Regexp.escape(JSON.generate(key))}\s*:\s*true/] or return nil
        new(line, key)
      rescue Error
        nil
      end

      # The enabledPlugins key in settings that turns this plugin on, from any marketplace, or nil.
      #: (untyped) -> String?
      def self.enabling_key(settings)
        plugins = settings.is_a?(Hash) ? settings["enabledPlugins"] : nil
        return nil unless plugins.is_a?(Hash)

        plugins.find { |name, on| on == true && name.to_s.split("@").first == PLUGIN }&.first
      end
      private_class_method :enabling_key

      # starting_at is the enabling entry's text as the file holds it, and key the enabledPlugins key it sets.
      #: (String, String) -> void
      def initialize(starting_at, key)
        @starting_at = starting_at
        @key = key
        freeze
      end

      # Whether the local settings file each user keeps sets this line's own key false, which Claude Code lets
      # outrank the team's line; no when that file is absent or unreadable.
      #: (Data::ProjectFiles) -> bool
      def turned_off_locally?(files)
        return false unless files.file?(LOCAL_PATH)

        settings = files.parse_json(files.read_text(LOCAL_PATH), LOCAL_PATH)
        plugins = settings.is_a?(Hash) ? settings["enabledPlugins"] : nil
        plugins.is_a?(Hash) && plugins[@key] == false
      rescue Error
        false
      end

      # The literal opening that locates the line in the file, as add-member's --starting-at takes it.
      #: String
      attr_reader :starting_at

      #: () -> String
      def path = PATH
    end
  end
end
