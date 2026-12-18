# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Whether a carried member's file changed outside it since the last full audit's base commit, as the next full
    # audit's request says it: changed or not; nothing outside git; or, where this history lacks that commit, as a
    # shallow clone may, why it cannot tell, since no commit after a missing one can be found, and none would read as
    # unchanged.
    class FileChangeOutsideMember
      # Why this history cannot tell: the last full audit's base commit is not in it.
      UNKNOWN_BECAUSE = "base_commit_not_in_history"

      # changed says whether the file changed, nil when nothing is said; unknown, that this history cannot tell.
      #: (bool?, ?unknown: bool) -> void
      def initialize(changed, unknown: false)
        @changed = changed
        @unknown = unknown
        freeze
      end

      # Outside git, or for a plugin member, whose file git holds no history of: nothing is said.
      NOT_SAID = new(nil) #: FileChangeOutsideMember

      # Where this history lacks the last full audit's base commit.
      UNKNOWN = new(nil, unknown: true) #: FileChangeOutsideMember

      # The field the request prints beside the carried assessment: file_changed_outside_member, or, where this
      # history cannot tell, file_change_unknown with why; none when nothing is said.
      #: () -> Hash[String, untyped]
      def shown
        return { "file_change_unknown" => UNKNOWN_BECAUSE } if @unknown

        { "file_changed_outside_member" => @changed }.compact
      end

      # Whether the file is known to have changed, a fact that fires.
      #: () -> bool
      def changed? = @changed == true
    end
  end
end
