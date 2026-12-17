# typed: strict
# frozen_string_literal: true

require "json"
require_relative "../data/project_resource_files"
require_relative "../data/project_files"
require_relative "../error"

module Principles
  module Models
    # The project settings that can change which Pi entries are available. Paths have the settings folder as base.
    class PiResourceSettings
      PATH = ".pi/settings.json"

      #: (Data::ProjectFiles) -> PiResourceSettings
      def self.read(files)
        return new({}) unless files.file?(PATH)

        settings = JSON.parse(files.read_text(PATH))
        settings.is_a?(Hash) ? new(settings) : new({}, error: "invalid_pi_settings")
      rescue JSON::ParserError, Error
        new({}, error: "unreadable_pi_settings")
      end

      #: (Hash[String, untyped], ?error: String?) -> void
      def initialize(settings, error: nil)
        @settings = settings.freeze #: Hash[String, untyped]
        @error = error
        freeze
      end

      #: (String) -> String?
      def unknown(kind)
        values = @settings.fetch(kind, [])
        return @error if @error
        return "invalid_pi_#{kind}" unless values.is_a?(Array) && values.all?(String)
        return "unresolved_pi_#{kind}_paths" if values.any? { |entry| unsupported?(entry) }

        nil
      end

      #: (String) -> Array[String]
      def added(kind)
        entries(kind).reject { |entry| entry.start_with?("+", "-", "!", "builtin:") || unsupported?(entry) }
                     .filter_map { |entry| local(entry, ".pi") }
      end

      #: (String, String, base: String) -> bool
      def excluded?(kind, path, base:)
        overrides = entries(kind)
        return true if overrides.any? { |entry| exact?(entry, "-", path, base) }
        return false if overrides.any? { |entry| exact?(entry, "+", path, base) }

        overrides.any? { |entry| glob?(entry, path, base) }
      end

      #: () -> bool?
      def skill_reader
        tools = reader_tools
        return nil unless tools

        names = tools.reject { |tool| tool.start_with?("+", "-") }
        names = %w[read bash] if names.empty? && tools.any?
        %w[read bash].any? { |tool| reader_enabled?(tool, tools, names) }
      end

      # Converts a supported, literal resource path to a path relative to the project. It does not follow links.
      #: (String, String) -> String?
      def local(entry, base)
        return if entry.empty? || entry.start_with?("/", "~") || entry.include?("\0")

        cleaned = Data::ProjectResourceFiles.clean_path("#{base}/#{entry}")
        cleaned unless cleaned == "." || cleaned == ".." || cleaned.start_with?("../")
      end

      private

      #: () -> Array[String]?
      def reader_tools
        return nil if @error

        tools = @settings.fetch("defaultTools", %w[read bash])
        tools if tools.is_a?(Array) && tools.all?(String)
      end

      #: (String, Array[String], Array[String]) -> bool
      def reader_enabled?(tool, tools, names)
        (names.include?(tool) || tools.include?("+#{tool}")) && !tools.include?("-#{tool}")
      end

      #: (String) -> Array[String]
      def entries(kind)
        values = @settings.fetch(kind, [])
        values.is_a?(Array) ? values.grep(String) : []
      end

      #: (String) -> bool
      def unsupported?(entry)
        return false if entry.start_with?("builtin:", "+builtin:", "-builtin:")

        path = entry.sub(/\A[+!-]/, "")
        resolved = local(path, ".pi")
        resolved.nil? || installed_path?(resolved) || (!entry.start_with?("!") && path.match?(/[*?\[]/))
      end

      #: (String) -> bool
      def installed_path?(path)
        path.start_with?(".pi/npm/", ".pi/git/") || path.split("/").intersect?(%w[.git node_modules vendor])
      end

      #: (String, String, String, String) -> bool
      def exact?(entry, prefix, path, base)
        entry.start_with?(prefix) && local(entry.delete_prefix(prefix), base) == path
      end

      #: (String, String, String) -> bool
      def glob?(entry, path, base)
        return false unless entry.start_with?("!")

        pattern = local(entry.delete_prefix("!"), base)
        pattern ? Data::ProjectResourceFiles.match?(pattern, path) : false
      end
    end
  end
end
