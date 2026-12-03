# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "installed_plugins"
require_relative "plugin_name"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # One copy of a plugin installed for the project, as a teammate's copy of it is upgraded: its install name,
    # NAME@MARKETPLACE, and each scope Claude Code's records here give it.
    class PluginUpgrade
      # Each copy of the plugin named plugin that plugins installed for this project, from any marketplace, with each
      # scope its records here give it, once; none where the registry holds none or cannot be read.
      #: (InstalledPlugins, String) -> Array[PluginUpgrade]
      def self.installed(plugins, plugin)
        plugins.names.select { PluginName.new(it).plugin == plugin }.filter_map do |name|
          scopes = plugins.installs(name).filter_map(&:scope).uniq
          new(name:, scopes:) unless scopes.empty?
        end
      rescue Error
        []
      end

      #: String
      attr_reader :name

      #: Array[String]
      attr_reader :scopes

      #: (name: String, scopes: Array[String]) -> void
      def initialize(name:, scopes:)
        @name = name
        @scopes = scopes
        freeze
      end

      # The marketplace a teammate updates before the plugin.
      #: () -> String
      def marketplace = PluginName.new(@name).marketplace
    end
  end
end
