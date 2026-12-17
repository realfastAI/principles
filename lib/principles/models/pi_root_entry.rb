# typed: strict
# frozen_string_literal: true

require_relative "../data/project_files"
require_relative "../error"

module Principles
  module Models
    # The project entry Pi is predicted to read when started at the root, independent of the caller.
    class PiRootEntry
      PATHS = %w[AGENTS.override.md AGENTS.md AGENTS.MD CLAUDE.md CLAUDE.MD].freeze #: Array[String]

      #: (Data::ProjectFiles) -> PiRootEntry
      def self.read(files)
        names = files.root_entries
        return new(status: "not_determined", reason: "unreadable_project_directory") unless names

        candidates = PATHS.select { |path| names.include?(path) && files.file?(path) }
        inspect_first(files, candidates)
      end

      #: (Data::ProjectFiles, Array[String]) -> PiRootEntry
      def self.inspect_first(files, candidates)
        path, *siblings = candidates
        return new(status: "absent") unless path

        files.read_text(path)
        new(status: "selected", path:, shadowed: siblings)
      rescue Error => e
        new(status: "not_determined", path:, reason: e.payload.fetch("code"))
      end
      private_class_method :inspect_first

      #: (status: String, ?path: String?, ?shadowed: Array[String]?, ?reason: String?) -> void
      def initialize(status:, path: nil, shadowed: nil, reason: nil)
        @status = status
        @path = path
        @shadowed = shadowed&.freeze #: Array[String]?
        @reason = reason
        freeze
      end

      #: () -> String?
      def selected_path = @status == "selected" ? @path : nil

      #: () -> Hash[String, untyped]
      def to_h = { "status" => @status, "path" => @path, "shadowed" => @shadowed, "reason" => @reason }.compact
    end
  end
end
