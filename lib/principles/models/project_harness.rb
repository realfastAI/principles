# typed: strict
# frozen_string_literal: true

require_relative "../data/project_files"
require_relative "hook_commands"
require_relative "loaded_files"
require_relative "member_loads"
require_relative "pi_member_loads"
require_relative "plugin_enabled_in_project_settings"
require_relative "report_hooks"
require_relative "runs_from"
require_relative "shipped_skill_descriptions"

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

      #: (PiProjectResources) -> PiMemberLoads
      def pi_member_loads(resources) = PiMemberLoads.read(@files, resources:)

      # The files the project loads into every session, from the instruction files hosts load by convention. Which
      # hooks name a file changes no count, so none are read, as at a commit.
      #: () -> LoadedFiles
      def always_loaded_files
        paths = @files.inventory.fetch("files").map { it.fetch("path") }
        LoadedFiles.of_texts(paths.map { [it, readable_text(it)] }, hooks: HookCommands.new({}))
      end

      # The skills the project ships in its plugin, with the description bytes each lists in its users' sessions.
      #: () -> ShippedSkillDescriptions
      def shipped_skill_descriptions
        found = @files.inventory(matching: [ShippedSkillDescriptions::GLOB], conventional: false)
        ShippedSkillDescriptions.new(found.fetch("files").map { [it.fetch("path"), readable_text(it.fetch("path"))] })
      end

      # The command hooks in each of paths present, the project settings files unless others are given.
      #: (?Array[String]) -> HookCommands
      def hook_commands(paths = HookCommands::SETTINGS) = HookCommands.read(@files, paths)

      # Whether the project wired this tool's hooks for Claude Code by hand before one pointed to the costs that
      # recurred, so nothing brings that hook here: neither the plugin or Pi extension this run comes from, nor a
      # plugin the project's settings enable and the local settings leave on.
      #: (RunsFrom) -> bool
      def wired_without_recurring_costs?(runs_from)
        return false if runs_from.session_start_hook_in_this_session? || plugin_on_for_the_project?

        hook_commands.wired_without?(ReportHooks::RECURRING_COSTS)
      end

      # The project settings line that enables the principles plugin for the team, or nil.
      #: () -> PluginEnabledInProjectSettings?
      def plugin_enabled_in_project_settings = PluginEnabledInProjectSettings.read(@files)

      # absolute's path inside the project, as a hook names the file a call edits, or nil when it is not a full path
      # into it.
      #: (String) -> String?
      def path_in_project(absolute) = @files.path_in_project(absolute)

      private

      # Whether the project's settings enable the plugin and the local settings do not turn it off.
      #: () -> bool
      def plugin_on_for_the_project?
        line = plugin_enabled_in_project_settings or return false
        !line.turned_off_locally?(@files)
      end

      # path's text, or nil when it cannot be read.
      #: (String) -> String?
      def readable_text(path)
        @files.read_text(path)
      rescue Error
        nil
      end
    end
  end
end
