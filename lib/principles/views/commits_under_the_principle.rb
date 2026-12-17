# typed: strict
# frozen_string_literal: true

require_relative "prompts"
require_relative "request_part"
require_relative "shell_word"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # A full audit's recent_decision_commits part, in git: where to find the recent decision the question asks the
    # agent to check, as the commits that changed the principle's map or any part of a member's file since its last
    # full audit's base commit, or ever when none is completed, each by short id and subject, newest first, and
    # whether older ones are left out, with the command that lists them.
    class CommitsUnderThePrinciple
      # The part's name in the request.
      PART = "recent_decision_commits" #: String

      # last_audited_commit is the last completed full audit's base commit, nil when none is; paths are the map's file
      # and each member's, relative to the project; commits the newest of them, each "<short id> <subject>", and more
      # whether older ones are left out.
      #: (last_audited_commit: String?, paths: Array[String], commits: Array[String], more: bool) -> void
      def initialize(last_audited_commit:, paths:, commits:, more:)
        @last_audited_commit = last_audited_commit
        @paths = paths
        @commits = commits
        @more = more
        freeze
      end

      # The part: which commits, why they are read, the commits and, past them, that more are older, and their command.
      #: () -> RequestPart
      def part
        which = @last_audited_commit ? "The commits since its last full audit that" : "The commits that"
        why = Prompts.text("assess-every-member/find-a-recent-decision-in-the-commits", which:)
        RequestPart.new(shown: { PART => { "why" => why, "commits" => @commits, **older } }, slots: {})
      end

      private

      # That more, older commits are left out and why, with the command listing them, not how many, since counting
      # them walks the whole history; nothing when none is.
      #: () -> Hash[String, String]
      def older
        return {} unless @more

        { "left_out" => "more, older, since a recent decision is among the newest #{@commits.size}; " \
                        "to list them: #{command}" }
      end

      # The git log listing the older commits, as the part reads them: on HEAD's first-parent line, past those listed.
      #: () -> String
      def command
        range = @last_audited_commit ? ["#{@last_audited_commit}..HEAD"] : []
        words = ["--first-parent", "--format=%h %s", "--skip", @commits.size.to_s, *range, "--", *@paths]
        "git log #{words.map { ShellWord.new(it).to_s }.join(" ")}"
      end
    end
  end
end
