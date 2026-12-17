# typed: strict
# frozen_string_literal: true

require "rubygems"
require_relative "../error"
require_relative "../data/claude_code_home"
require_relative "plugin_name"
require_relative "recorded_installs_here"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The install of the principles plugin a running copy belongs to, so an outdated copy's person updates that one
    # and no other. The copy's own folder names it, which says what loaded; the project alone does not, since it may
    # have several installs, and PluginInstall only predicts which of them loads.
    class RunningInstall
      # The plugin's own name, in whatever marketplace it came from.
      PLUGIN = "principles"

      # A running copy: the real path of its root folder, the version running, and the folder it was started in, or
      # nil when that is gone.
      class Copy
        #: String
        attr_reader :folder, :version
        #: String?
        attr_reader :started_in

        #: (folder: String, version: String, ?started_in: String?) -> void
        def initialize(folder:, version:, started_in: nil)
          @folder = folder
          @version = version
          @started_in = started_in
          freeze
        end

        # The marketplace of a copy the host installed, whose folder it names MARKETPLACE/principles/VERSION, or nil
        # for a folder of any other shape.
        #: () -> String?
        def marketplace
          marketplace, plugin = @folder.split("/")[-3..-2]
          marketplace if plugin == PLUGIN
        end
      end

      # The install copy belongs to for the project at project, whose main checkout is at main_checkout, as Claude
      # Code's records here give it; unknown when none does or they cannot be read.
      #: (Copy, Data::ClaudeCodeHome, project: String, main_checkout: String) -> RunningInstall
      def self.of(copy, claude_code, project:, main_checkout:)
        installs = RecordedInstallsHere.new(claude_code, project:, main_checkout:, started_in: copy.started_in)
        updated(copy, installs) || recorded(copy, installs) || new("unknown")
      rescue Error
        new("unknown")
      end

      # A copy run from the command line at version, which no plugin record names: a gem's, stamped with its release,
      # or a checkout's or an archive's, whose version names a commit.
      #: (String) -> RunningInstall
      def self.from_command_line(version) = new(Gem::Version.new(version).prerelease? ? "checkout" : "gem")

      # The install recorded in copy's own folder.
      #: (Copy, RecordedInstallsHere) -> RunningInstall?
      def self.recorded(copy, installs)
        row = installs.in_folder(PLUGIN, copy.folder) or return
        new("installed", name: row["name"], scope: row["scope"])
      end
      private_class_method :recorded

      # The install of copy's plugin a restart would load, where it is at a higher version than copy: an update moved it
      # on while copy kept running.
      #: (Copy, RecordedInstallsHere) -> RunningInstall?
      def self.updated(copy, installs)
        marketplace = copy.marketplace or return
        row = installs.newer_first(copy.version, "#{PLUGIN}@#{marketplace}") or return
        new("updated", name: row["name"], scope: row["scope"], updated_to: row["version"])
      end
      private_class_method :updated

      # What is known of the install: installed, with the name and scope that update it; updated, where only a
      # restart is missing; gem or checkout, for a run from the command line; or unknown.
      #: String
      attr_reader :state

      # Its install name, NAME@MARKETPLACE, its scope, and the version it was updated to.
      #: String?
      attr_reader :name, :scope, :updated_to

      # What a command that updates it names: its install name, the marketplace it came from, updated first, and its
      # scope; nil when no record gives them.
      #: () -> { name: String, marketplace: String, scope: String }?
      def names
        name = @name or return

        { name:, marketplace: PluginName.new(name).marketplace, scope: @scope.to_s }
      end

      #: (String, ?name: String?, ?scope: String?, ?updated_to: String?) -> void
      def initialize(state, name: nil, scope: nil, updated_to: nil)
        @state = state
        @name = name
        @scope = scope
        @updated_to = updated_to
        freeze
      end
    end
  end
end
