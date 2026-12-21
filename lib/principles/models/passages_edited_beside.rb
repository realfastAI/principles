# typed: strict
# frozen_string_literal: true

require_relative "member"
require_relative "members_sharing_lines"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The passages an edit to one member changed beside, on their own lines: each other passage member, of any map,
    # sharing a line with it, whose own text reads the same at a commit and now while its whole lines do not, as
    # text added before a mid-line opening or after an ending does. Its text unchanged, nothing else lists it, so
    # the row that lists the edit names it, and the agent judges whether its principle needs a look (057). An edit
    # on a later line names nothing, and neither does one to a member with no opening, a section or a whole file,
    # since its text is its whole lines.
    class PassagesEditedBeside
      # member is principle_id's, found now in project; refuses as Project#located_text does when it cannot be.
      #: (Project, Member, principle_id: String) -> void
      def initialize(project, member, principle_id:)
        @project = project
        sharing = MembersSharingLines.of(project, member).across_maps(principle_id)
        @sharing = sharing #: Array[[String, Member, LocatedText]]
        freeze
      end

      # The passages whose own lines changed outside them since commit, each as "PRINCIPLE: MEMBER_ID".
      #: (since: String) -> Array[String]
      def named(since:)
        at_since = @project.history.at(since)
        @sharing.filter_map { |id, other, found| "#{id}: #{other.id}" if edited_beside?(at_since, other, found) }
      end

      private

      # Whether other, a passage found now as found, reads the same at at_since, on lines that read otherwise.
      #: (ProjectAtCommit, Member, LocatedText) -> bool
      def edited_beside?(at_since, other, found)
        locator = other.locator
        return false unless locator.starting_at && at_since.hash_of(other) == found.sha256

        before = at_since.lines(locator)
        !before.nil? && before != @project.member_file(other.path).lines_of(locator)
      end
    end
  end
end
