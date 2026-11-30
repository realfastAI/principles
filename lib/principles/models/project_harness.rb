# typed: strict
# frozen_string_literal: true

require_relative "../data/project_files"
require_relative "hook_commands"
require_relative "loaded_files"
require_relative "member_loads"
require_relative "plugin_enabled_in_project_settings"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # What a host's harness reads from the project's files: the hooks its settings name, when each member loads,
    # the files members load, the settings line that enables the principles plugin, and where a file a hook names
    # sits in the project.
    class ProjectHarness
      #: (Data::ProjectFiles) -> void
      def initialize(files)
        @files = files
        freeze
      end

      # Each member's MemberLoads by id: when each host loads it into context, with the size of what loads, and
      # the project hooks whose commands name its file, read once for them all unless the caller already read them.
      #: (PrincipleMembers, ?HookCommands) -> Hash[String, MemberLoads]
      def member_loads(members, hooks = hook_commands)
        members.to_h { |member| [member.id, MemberLoads.read(@files, member.locator, hooks: hooks)] }
      end

      # The files members load, each read whole once, with the project's hooks as hooks read them.
      #: (PrincipleMembers, HookCommands) -> LoadedFiles
      def loaded_files(members, hooks) = LoadedFiles.read(@files, members, hooks: hooks)

      # The command hooks in each of paths present, the project settings files unless others are given.
      #: (?Array[String]) -> HookCommands
      def hook_commands(paths = HookCommands::SETTINGS) = HookCommands.read(@files, paths)

      # The project settings line that enables the principles plugin for the team, or nil.
      #: () -> PluginEnabledInProjectSettings?
      def plugin_enabled_in_project_settings = PluginEnabledInProjectSettings.read(@files)

      # absolute's path inside the project, as a hook names the file a call edits, or nil when it is not a full path
      # into it.
      #: (String) -> String?
      def path_in_project(absolute) = @files.path_in_project(absolute)
    end
  end
end
