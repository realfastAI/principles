# typed: strict
# frozen_string_literal: true

require_relative "project_history"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The commits a full audit's recent decision may be in: those on HEAD's first-parent line that changed the
    # principle's map or any part of a member's file since its last full audit, or all of them when none is completed,
    # newest first, read from git no further than one past those it lists, so a long history is not walked to count
    # the rest.
    class RecentDecisionCommits
      # How many it lists at most: a recent decision is among the newest commits, and the index that prints them is
      # read first, so it stays small.
      BOUND = 20 #: Integer

      # The commits under paths, the map's file and each member's, since last_audited_commit, the last completed full
      # audit's base commit, or every one when it is nil; none outside git.
      #: (ProjectHistory, Array[String], since: String?) -> RecentDecisionCommits
      def self.of(history, paths, since:) = new(history.commits_touching(paths, since: since, limit: BOUND + 1))

      # commits, newest first, each with its short id under commit and its subject, one more than BOUND at most.
      #: (Array[Hash[String, String]]) -> void
      def initialize(commits)
        @commits = commits
        freeze
      end

      # Whether any commit changed the principle in that span, so there is a recent decision to look for at all.
      #: () -> bool
      def any? = !@commits.empty?

      # The newest BOUND of them, each as its short id and subject on one line, as git log --format="%h %s" prints it.
      #: () -> Array[String]
      def listed = @commits.first(BOUND).map { "#{it.fetch("commit")} #{it.fetch("subject")}" }

      # Whether older ones are past those listed.
      #: () -> bool
      def more? = @commits.size > BOUND
    end
  end
end
