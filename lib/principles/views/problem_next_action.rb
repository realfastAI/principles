# typed: strict
# frozen_string_literal: true

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # list-member-problems' next step as values: the line asking to commit files before any audit, kept apart so
    # --short can print it before everything else without finding it in text, the lines after it, and whether they
    # name a command, before which --short names the project once.
    class ProblemNextAction
      #: String?
      attr_reader :commit_first

      #: String
      attr_reader :after_commit

      # commit_first is the line asking to commit, or nil; after_commit the rest, each kind of action, or nil where it
      # does not apply, each printed on lines of its own, so empty when nothing else applies; acknowledges, whether
      # they offer an acknowledgement, a one-member audit.
      #: (commit_first: String?, after_commit: Array[String?], names_a_command: bool, acknowledges: bool) -> void
      def initialize(commit_first:, after_commit:, names_a_command:, acknowledges:)
        @commit_first = commit_first
        @after_commit = after_commit.compact.join("\n") #: String
        @names_a_command = names_a_command
        @acknowledges = acknowledges
        freeze
      end

      #: () -> bool
      def names_a_command? = @names_a_command

      #: () -> bool
      def acknowledges? = @acknowledges

      # The whole next step, as list-member-problems' JSON prints it under next_action: the commit line first, or
      # nothing_changed when there is no step.
      #: (String) -> String
      def in_full(nothing_changed)
        whole = [@commit_first, @after_commit].compact.reject(&:empty?).join("\n")
        whole.empty? ? nothing_changed : whole
      end
    end
  end
end
