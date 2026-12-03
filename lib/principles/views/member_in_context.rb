# typed: strict
# frozen_string_literal: true

require_relative "prompts"

module Principles
  module Views
    # When Claude Code puts a member's file in the agent's context, in plain words, and the bytes that costs each
    # time, from MemberLoads#claude_code's plain values, so an agent placing guidance sees its cost before it judges.
    class MemberInContext
      # Each moment Claude Code loads a file at, in plain words; files and paths_field moments are worded apart.
      MOMENTS = {
        "session_start" => "every session",
        "on_invocation" => "each time the skill is invoked",
        "on_delegation" => "each time the subagent is started, in its own context",
        "not_loaded" => "never by itself",
        "no_known_carrier" => "read on demand"
      }.freeze #: Hash[String, String]

      # What runs a file that is never loaded, or reads it as it runs, in plain words.
      RUN_BY = {
        "check" => "it runs as a check, or a check reads it",
        "hook" => "a hook runs it, and only what it prints reaches context",
        "host_for_hooks" => "its host reads it to run hooks"
      }.freeze #: Hash[String, String]

      # The moments a whole file loads at without the agent choosing to read it.
      ASKED_AT = %w[session_start on_files].freeze #: Array[String]

      # loads is MemberLoads#claude_code for the member.
      #: (Hash[String, untyped]) -> void
      def initialize(loads)
        @loads = loads
        freeze
      end

      # The question, asked only when the whole file loads by itself in every session or with files a session reads,
      # where guidance costs context in sessions that never need it; it ends with a space, or is empty.
      #: () -> String
      def note
        return "" unless ASKED_AT.include?(@loads.fetch("when")) && !@loads["skill_part"]

        facts = to_h.fetch("in_context")
        "#{Prompts.text("find-a-principle-to-map/ask-whether-a-page-read-on-demand-would-serve",
                        when: facts.fetch("when"), cost: cost(facts))} "
      end

      # This note asks nothing of other maps, so it never adds the scope-or-join question.
      #: () -> bool
      def asks_scope_or_join? = false

      #: () -> Hash[String, untyped]
      def to_h
        description = @loads["description"]
        { "in_context" => { "when" => words(@loads), **bytes,
                            **(description ? { "description_when" => words(description) } : {}) } }
      end

      private

      # What the file costs each time, with the member's own share, which a page read on demand would move out.
      #: (Hash[String, untyped]) -> String
      def cost(facts)
        bytes = facts["bytes_each_time"]
        return "its size unread each time" unless bytes

        own = facts["member_bytes"]
        "#{bytes} bytes each time#{", #{own} of them this member's" if own}"
      end

      # A whole file loads, so it costs the file's bytes; a skill's description member costs only its own. The
      # member's own bytes sit beside them, its share of what loads, equal to it for a whole file or a description.
      #: () -> Hash[String, Integer]
      def bytes
        own = @loads["member_bytes"]
        size = @loads["file_bytes"] || (own if @loads["skill_part"])
        { **(size ? { "bytes_each_time" => size } : {}), **(own ? { "member_bytes" => own } : {}) }
      end

      #: (Hash[String, untyped]) -> String
      def words(moment)
        when_loaded = moment.fetch("when")
        run_by = moment["run_by"]
        return "#{MOMENTS.fetch(when_loaded)}; #{RUN_BY.fetch(run_by)}" if run_by
        return MOMENTS.fetch(when_loaded, "not determined") unless when_loaded == "on_files"

        files = moment["files"]
        return "each session that reads a file under #{files.join(", ")}" if files

        "each session that reads a file its paths field matches"
      end
    end
  end
end
