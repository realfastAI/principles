# typed: strict
# frozen_string_literal: true

require_relative "../data/project_files"
require_relative "candidate_inventory"
require_relative "guidance_search_paths"
require_relative "mapped_principles"
require_relative "pi_use"
require_relative "project_history"
require_relative "survey_search_paths"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The survey of a project's files that look like agent guidance: every candidate, or only the outlines an agent
    # names after reading it.
    class CandidateSurvey
      # recorded gives the project's recorded guidance search paths and mapped the principles it maps, each asked only
      # by a survey that needs it, since outlines named literally read neither.
      #: (Data::ProjectFiles, ProjectHistory, recorded: ^() -> GuidanceSearchPaths, mapped: ^() -> MappedPrinciples)
      #|  -> void
      def initialize(files, history, recorded:, mapped:)
        @files = files
        @history = history
        @recorded = recorded
        @mapped = mapped
        freeze
      end

      # What list-candidate-files found, as CandidateInventory reads it from the project, after a commit when given.
      #: (?after: String?, ?also: Array[String], ?only: Array[String], ?running_in_pi: bool) -> CandidateInventory
      def candidates(after: nil, also: [], only: [], running_in_pi: false)
        pi_resources = PiUse.new(@files).resources(running_in_pi:) if only.empty?
        search_paths = SurveySearchPaths.new(recorded: @recorded.call.globs, also:, only:, pi_resources:)
        mapped = after ? @mapped.call.readable_paths : []
        CandidateInventory.read(@files, @history, search_paths:, after:, mapped:)
      end

      #: (Array[String]) -> CandidateInventory
      def outlines(paths) = CandidateInventory.requested(@files, @history, paths:)
    end
  end
end
