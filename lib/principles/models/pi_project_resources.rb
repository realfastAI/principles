# typed: strict
# frozen_string_literal: true

require_relative "../data/project_files"
require_relative "pi_root_entry"
require_relative "pi_resource_settings"
require_relative "pi_skill_entries"
require_relative "pi_extension_entries"

module Principles
  module Models
    # The project-local resource entries shared by Pi's survey, read estimates and edit checks.
    class PiProjectResources
      SYSTEM_ROLES = {
        ".pi/SYSTEM.md" => "system", ".pi/APPEND_SYSTEM.md" => "append_system"
      }.freeze #: Hash[String, String]
      PRACTICES = %w[pi-settings pi-extension].freeze

      #: (Data::ProjectFiles) -> PiProjectResources
      def self.read(files) = new(files, PiResourceSettings.read(files))

      #: (Data::ProjectFiles, PiResourceSettings) -> void
      def initialize(files, settings)
        @files = files
        @settings = settings
      end

      #: PiResourceSettings
      attr_reader :settings

      #: () -> Hash[String, String]
      def skills
        @skills ||= skill_entries.paths_and_bases #: Hash[String, String]?
      end

      #: () -> Array[String]
      def extensions
        @extensions ||= PiExtensionEntries.new(@files, @settings).selected #: Array[String]?
      end

      #: () -> Array[String]
      def named
        entries = PiRootEntry::PATHS & Array(@files.root_entries)
        fixed = [*entries, PiResourceSettings::PATH, *SYSTEM_ROLES.keys].select { |path| @files.file?(path) }
        fixed | skills.keys | extensions
      end

      #: () -> Array[String]
      def support
        roots = [*PiSkillEntries::ROOTS, PiExtensionEntries::ROOT]
        @settings.added("skills").concat(@settings.added("extensions")).each do |root|
          roots << root if @files.local_folder?(root)
        end
        roots.flat_map { |root| @files.resource_files(root) }.uniq - named
      end

      #: (String) -> bool
      def custom_skill_ignore?(path) = skill_entries.custom_ignore_rules?(path)

      #: (String) -> bool
      def skill_excluded?(path) = @settings.excluded?("skills", path, base: skills.fetch(path))

      # Choose the relevant first-edit page, without treating an extension helper as an entry.
      #: (String) -> String?
      def practice_for(path)
        return "pi-settings" if path == PiResourceSettings::PATH
        return "instructions" if instruction?(path)
        return "skill" if skill_path?(path) && skills.key?(path)
        return "pi-extension" if extension_path?(path) && extensions.include?(path)

        nil
      end

      private

      #: () -> PiSkillEntries
      def skill_entries = PiSkillEntries.new(@files, @settings)

      #: (String) -> bool
      def instruction?(path) = PiRootEntry::PATHS.include?(path.split("/").last) || SYSTEM_ROLES.key?(path)

      #: (String) -> bool
      def skill_path?(path)
        path.end_with?(".md") && below_resource?(path, PiSkillEntries::ROOTS + @settings.added("skills"))
      end

      #: (String) -> bool
      def extension_path?(path)
        path.match?(PiExtensionEntries::SOURCE) &&
          below_resource?(path, [PiExtensionEntries::ROOT, *@settings.added("extensions")])
      end

      #: (String, Array[String]) -> bool
      def below_resource?(path, candidates)
        candidates.any? { |root| path == root || path.start_with?("#{root}/") }
      end
    end
  end
end
