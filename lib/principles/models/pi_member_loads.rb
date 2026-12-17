# typed: strict
# frozen_string_literal: true

require_relative "../data/project_files"
require_relative "pi_project_resources"
require_relative "pi_skill_text"
require_relative "text_size"

module Principles
  module Models
    # The read-only Pi companion to Claude Code load facts; it is never written into an audit record.
    class PiMemberLoads
      BASIS = {
        "host" => "pi", "version" => "1.7.0", "kind" => "project_local_prediction",
        "session_start_assumption" => "trusted_project_root", "session_overrides" => "not_modelled"
      }.freeze #: Hash[String, String]
      FILE_SIZE = %w[file_bytes estimated_tokens].freeze

      #: (Data::ProjectFiles, ?resources: PiProjectResources) -> PiMemberLoads
      def self.read(files, resources: PiProjectResources.read(files))
        new(files, resources, PiRootEntry.read(files).to_h)
      end

      #: (Data::ProjectFiles, PiProjectResources, Hash[String, untyped]) -> void
      def initialize(files, resources, entry)
        @files = files
        @resources = resources
        @entry = entry
        @entry_target = linked_target(files, entry) #: String?
        @skill_texts = {} #: Hash[String, PiSkillText?]
      end

      #: (String) -> Hash[String, untyped]
      def for_path(path)
        return entry_load(path) if PiRootEntry::PATHS.include?(path) || path == @entry_target
        return skill_load(path) if @resources.skills.key?(path)

        role = PiProjectResources::SYSTEM_ROLES[path]
        role ? full_file(path, "when" => "session_start", "role" => role) : other_load(path)
      end

      private

      #: (Data::ProjectFiles, Hash[String, untyped]) -> String?
      def linked_target(files, entry)
        path = entry["path"]
        return unless entry["status"] == "selected" && path.is_a?(String)

        target = files.leads_to(path)
        target unless target == path
      end

      #: (String) -> Hash[String, untyped]
      def entry_load(path)
        state = @entry["status"]
        return unknown(@entry["reason"].to_s) if state == "not_determined"
        return entry_text(path) if path == @entry["path"] || path == @entry_target
        if Array(@entry["shadowed"]).include?(path)
          return { "when" => "not_loaded", "shadowed_by" => @entry.fetch("path") }
        end

        not_loaded("not selected as a root entry file")
      end

      #: (String) -> Hash[String, untyped]
      def entry_text(path)
        via = path == @entry_target ? { "via" => @entry["path"] } : {}
        full_file(path, { "when" => "session_start", "role" => "project_instructions", **via })
      end

      #: (String) -> Hash[String, untyped]
      def other_load(path)
        return not_loaded("Pi reads settings as configuration, not prompt text") if path == PiResourceSettings::PATH
        if PiRootEntry::PATHS.include?(path.split("/").last)
          return not_loaded("not a root entry in a project-root launch")
        end
        if @resources.extensions.include?(path)
          return not_loaded("Pi runs extension code; its source is not prompt text")
        end

        { "when" => "no_known_carrier" }
      end

      #: (String) -> Hash[String, untyped]
      def skill_load(path)
        availability = unavailable_skill(path)
        return availability if availability

        skill = skill_text(path) or return unknown("unreadable_pi_skill")
        reason = skill.error
        return unknown(reason) if reason
        return not_loaded("skill has no usable description") unless skill.described?
        return unknown("conflicting_pi_skill_name") if duplicate_name?(path, skill.name)

        skill_body(path, skill)
      end

      #: (String) -> Hash[String, untyped]?
      def unavailable_skill(path)
        reason = @resources.settings.unknown("skills")
        return unknown(reason) if reason
        return not_loaded("excluded by Pi project settings") if @resources.skill_excluded?(path)

        unknown("unmodelled_pi_skill_ignore_rules") if @resources.custom_skill_ignore?(path)
      end

      #: (String, PiSkillText) -> Hash[String, untyped]
      def skill_body(path, skill)
        reader = @resources.settings.skill_reader
        return unknown("unresolved_pi_default_tools") if reader.nil?

        full_file(path, "when" => "on_invocation", "description" => skill.description_load(reader))
      end

      #: (String, String?) -> bool
      def duplicate_name?(path, name)
        @resources.skills.keys.any? do |other|
          next false if path == other || @resources.skill_excluded?(other)

          skill = skill_text(other)
          skill&.described? && skill.name == name
        end
      end

      #: (String) -> PiSkillText?
      def skill_text(path)
        @skill_texts.fetch(path) { @skill_texts[path] = read_skill(path) }
      end

      #: (String) -> PiSkillText?
      def read_skill(path)
        PiSkillText.new(path, @files.read_text(path))
      rescue Error
        nil
      end

      #: (String, Hash[String, untyped]) -> Hash[String, untyped]
      def full_file(path, facts)
        facts.merge(TextSize.new(@files.read_text(path)).under(FILE_SIZE))
      rescue Error => e
        unknown(e.payload.fetch("code"))
      end

      #: (String) -> Hash[String, untyped]
      def unknown(reason) = { "when" => "not_determined", "reason" => reason }

      #: (String) -> Hash[String, untyped]
      def not_loaded(reason) = { "when" => "not_loaded", "reason" => reason }
    end
  end
end
