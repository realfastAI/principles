# typed: strict
# frozen_string_literal: true

require_relative "invocation"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # change-principle-id's result: the files it wrote and removed, and what is left for the agent to change.
    class PrincipleRenamed
      #: (Invocation, in_git: bool) -> void
      def initialize(invocation, in_git:)
        @invocation = invocation
        @in_git = in_git
        freeze
      end

      #: (String, wrote: Array[String], removed: Array[String]) -> Hash[String, untyped]
      def to_h(id, wrote:, removed:)
        commit = @in_git ? "Commit the files removed and written together, so git sees the move.\n" : ""
        { "status" => "renamed", "principle_id" => id, "wrote" => wrote, "removed" => removed,
          "next_action" => "#{commit}Prose, tickets and history that name the old id keep it; change any you want " \
                           "to name the new one.\nSee the principle: #{@invocation.in_project("show-principle", id)}" }
      end
    end
  end
end
