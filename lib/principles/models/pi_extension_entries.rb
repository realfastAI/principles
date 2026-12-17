# typed: strict
# frozen_string_literal: true

require "json"
require_relative "../data/project_files"
require_relative "pi_resource_settings"

module Principles
  module Models
    # Project-local extension code starts at an entry, not at every TypeScript file near it.
    class PiExtensionEntries
      ROOT = ".pi/extensions"
      SOURCE = /\.(?:ts|js)\z/

      #: (Data::ProjectFiles, PiResourceSettings) -> void
      def initialize(files, settings)
        @files = files
        @settings = settings
        freeze
      end

      #: () -> Array[String]
      def selected
        direct = entries_at(ROOT, @files.resource_files(ROOT))
        extra = @settings.added("extensions").flat_map { |path| entries_at(path, @files.resource_files(path)) }
        (direct | extra).reject { |path| @settings.excluded?("extensions", path, base: ".pi") }.sort
      end

      private

      #: (String, Array[String]) -> Array[String]
      def entries_at(base, paths)
        return paths.grep(SOURCE) if paths == [base]

        explicit = declared(base, paths)
        return explicit unless explicit.empty?

        groups = paths.group_by { |path| path.delete_prefix("#{base}/").split("/", 2).first }
        groups.flat_map { |first, children| entry_below("#{base}/#{first}", children) }
      end

      #: (String, Array[String]) -> Array[String]
      def entry_below(path, children)
        return children.grep(SOURCE) if children == [path]

        declared(path, children)
      end

      #: (String, Array[String]) -> Array[String]
      def declared(base, paths)
        manifest = "#{base}/package.json"
        listed = manifest_entries(manifest, base) if paths.include?(manifest)
        matched = Array(listed) & paths
        return matched unless matched.empty?

        index = ["#{base}/index.ts", "#{base}/index.js"].find { |path| paths.include?(path) }
        index ? [index] : []
      end

      #: (String, String) -> Array[String]
      def manifest_entries(manifest, base)
        json = JSON.parse(@files.read_text(manifest))
        pi = json["pi"] if json.is_a?(Hash)
        paths = pi["extensions"] if pi.is_a?(Hash)
        return [] unless paths.is_a?(Array)

        paths.grep(String).filter_map { |entry| @settings.local(entry, base) }
      rescue JSON::ParserError, Error
        []
      end
    end
  end
end
