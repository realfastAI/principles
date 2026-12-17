# typed: strict
# frozen_string_literal: true

require_relative "../data/project_resource_files"
require_relative "guidance_search_path"
require_relative "pi_project_resources"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The project's recorded guidance search paths and this invocation's temporary selections, combined once.
    # Selections made with only replace both the recorded paths and the places hosts load by convention, so a
    # survey after a search path is added reads just the files it matches.
    class SurveySearchPaths
      #: Array[String]
      attr_reader :globs

      #: (recorded: Array[String], also: Array[String], ?only: Array[String],
      #|  ?pi_resources: PiProjectResources?) -> void
      def initialize(recorded:, also:, only: [], pi_resources: nil)
        @pi = only.empty? ? pi_resources : nil #: PiProjectResources?
        @conventional = only.empty? #: bool
        kept = @conventional ? recorded : [] #: Array[String]
        @recorded = kept.map { |glob| GuidanceSearchPath.new(glob).glob }.uniq.freeze #: Array[String]
        @globs = (@recorded | (also + only).map { |glob| GuidanceSearchPath.new(glob).glob }).freeze #: Array[String]
        freeze
      end

      # Whether the survey lists the places hosts load by convention as well as these globs' matches.
      #: () -> bool
      def conventional? = @conventional

      # Scan the project's normal defaults and any enabled Pi resources without making support paths explicit.
      #: (Data::ProjectFiles, extra: Array[String]) -> Hash[String, untyped]
      def inventory(files, extra:)
        pi = @pi
        return files.inventory(also: extra, matching: globs, conventional: conventional?) unless pi

        support = pi.support
        found = files.inventory(also: extra | pi.named | support, matching: globs, conventional: true)
        folded = support.reject { |path| extra.include?(path) || selected?(path) }
        found.merge("selected_files" => found.fetch("selected_files", []) - folded, "folded_files" => folded)
      end

      # Saved provenance is distinct from all match counts; omit it when the project records no search paths.
      #: () -> Hash[String, untyped]
      def recorded_listing = @recorded.empty? ? {} : { "recorded_guidance_search_paths" => @recorded }

      private

      #: (String) -> bool
      def selected?(path)
        globs.any? { |glob| Data::ProjectResourceFiles.match?(glob, path) }
      end
    end
  end
end
