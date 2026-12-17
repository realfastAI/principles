# typed: strict
# frozen_string_literal: true

require_relative "../data/project_files"
require_relative "pi_resource_settings"

module Principles
  module Models
    # Pi's conventional skill entries and local additions, with the base that gives each override meaning.
    class PiSkillEntries
      PI_ROOT = ".pi/skills"
      AGENTS_ROOT = ".agents/skills"
      ROOTS = [PI_ROOT, AGENTS_ROOT].freeze #: Array[String]

      #: (Data::ProjectFiles, PiResourceSettings) -> void
      def initialize(files, settings)
        @files = files
        @settings = settings
        freeze
      end

      #: () -> Hash[String, String]
      def paths_and_bases
        explicit = @settings.added("skills").flat_map { |path| at(path) }.to_h { |path| [path, ".pi"] }
        shared = at(AGENTS_ROOT).to_h { |path| [path, ".agents"] }
        regular = at(PI_ROOT).to_h { |path| [path, ".pi"] }
        shared.merge(regular).merge(explicit)
      end

      # The bounded forecast leaves skills with custom directory exclusions unresolved.
      #: (String) -> bool
      def custom_ignore_rules?(path)
        roots = ROOTS + @settings.added("skills")
        roots.any? do |root|
          path.start_with?("#{root}/") && directories_within(root, path).any? { |directory| ignored_rules?(directory) }
        end
      end

      private

      #: (String, String) -> Array[String]
      def directories_within(root, path)
        parent = path.rpartition("/").first
        parts = parent.delete_prefix(root).split("/").reject(&:empty?)
        [root, *parts.each_index.map { |index| "#{root}/#{parts.take(index + 1).join("/")}" }]
      end

      #: (String) -> bool
      def ignored_rules?(directory)
        %w[.gitignore .ignore .fdignore].any? { |name| @files.file?("#{directory}/#{name}") }
      end

      #: (String) -> Array[String]
      def at(root)
        paths = @files.resource_files(root).select do |path|
          path.end_with?(".md") && !path.split("/").last.to_s.start_with?(".")
        end
        return paths if paths == [root]

        directories = declared_skill_folders(paths)
        paths.select { |path| entry?(path, root, directories) }
      end

      #: (Array[String]) -> Array[String]
      def declared_skill_folders(paths)
        paths.select { |path| path.split("/").last == "SKILL.md" }.map { |path| path.rpartition("/").first }
      end

      #: (String, String, Array[String]) -> bool
      def entry?(path, root, directories)
        dir = path.rpartition("/").first
        return false if directories.any? { |ancestor| dir.start_with?("#{ancestor}/") }
        return path.split("/").last == "SKILL.md" if directories.include?(dir)

        root == AGENTS_ROOT ? dir != root : dir == root
      end
    end
  end
end
