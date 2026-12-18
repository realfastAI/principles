# typed: strict
# frozen_string_literal: true

require_relative "invocation"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # remove-principle's result: the map it removed and what is left to inspect, the one map write that asks no
    # question, apart from MapResult, which prints the writes that do.
    class MapRemoved
      # in_git says whether the project is in git, where a tracked map's removal is committed.
      #: (Invocation, in_git: bool) -> void
      def initialize(invocation, in_git:)
        @invocation = invocation
        @in_git = in_git
        freeze
      end

      # Removal changes an entry rather than writing a file; an untracked deleted map needs no git commit.
      #: (String, file: String) -> Hash[String, untyped]
      def removed(id, file:)
        commit = @in_git ? "If this map was tracked, commit its removal.\n" : ""
        { "status" => "removed", "principle_id" => id, "wrote" => [], "removed" => [file],
          "next_action" => "This map is inactive in routine reports. Any retained findings remain unresolved.\n" \
                           "Inspect a readable retained record, if one exists: " \
                           "#{@invocation.in_project("show-audit", id)}\n" \
                           "#{commit}Inspect the remaining maps: #{@invocation.in_project("list-principles")}" }
      end
    end
  end
end
