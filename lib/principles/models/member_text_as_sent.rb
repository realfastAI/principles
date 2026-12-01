# typed: strict
# frozen_string_literal: true

require_relative "agent_loads"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # A member's text as a host sends it. A host lists a skill by its frontmatter description's value, on one line
    # after the skill's name, so a frontmatter field is that value alone: without its key, a block scalar's indicator
    # or the quotes round it. Its lines are matched one by one, stripped, so a folded value's lines still match the
    # one line the host joins them into. A whole subagent file is sent twice over: its file as the subagent's own
    # prompt, and its description's value in the agent listing, so it is measured by both.
    class MemberTextAsSent
      # The text of the member locator finds in project, a field when locator queries one, with the description a
      # whole subagent file is listed by.
      #: (Project, Locator) -> MemberTextAsSent
      def self.of(project, locator)
        text = project.member_text(locator)
        return new(text, field: !locator.query.nil?) unless agent_file?(locator)

        new(text, field: false, listed: AgentLoads.new(locator.path, text).description_text)
      end

      # Whether locator finds a whole subagent file, which the agent listing names by its description.
      #: (Locator) -> bool
      def self.agent_file?(locator) = locator.whole_file? && AgentLoads::AGENT_FILE.match?(locator.path)
      private_class_method :agent_file?

      # listed is the description field's lines as written, which a listing sends by its value alone.
      #: (String, field: bool, ?listed: String?) -> void
      def initialize(text, field:, listed: nil)
        @text = text
        @field = field
        @listed = listed
        freeze
      end

      #: () -> String
      def to_s
        return "#{@text.chomp}\n#{self.class.new(@listed, field: true)}" if @listed
        return @text unless @field

        @text.sub(/\A[\w-]+:[ \t]*(?:[>|][-+]?[ \t]*\n)?/, "").sub(/\A(["'])(.*)\1\s*\z/m, '\2')
      end
    end
  end
end
