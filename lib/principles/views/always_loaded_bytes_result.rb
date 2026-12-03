# typed: strict
# frozen_string_literal: true

require_relative "prompts"
require_relative "request_part"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # How the meta-principle's full audit states the bytes the project loads into every session, by carrier, as facts
    # for the agent to weigh.
    class AlwaysLoadedBytesResult
      # The part this lists, by the name the request prints it under and start-audit --part takes.
      PART = "always_loaded_bytes" #: String

      # Why the part gives no total at the last audit: none completed, no git to read it from, or a base commit git
      # does not have.
      FIRST_AUDIT = "first_audit" #: String
      OUTSIDE_GIT = "outside_git" #: String
      COMMIT_NOT_FOUND = "commit_not_found" #: String

      # loaded is the total and carriers LoadedFiles#always_loaded gives; at_last_audit the commit the last completed
      # audit was based on with the total there, or which of the three reasons there is none. shipped is the total and
      # skills ShippedSkillDescriptions#listed gives, or nil when the project ships none, and shipped_at_last_audit
      # their total at that commit, or nil when there is none.
      #: (Hash[String, untyped], at_last_audit: (Hash[String, untyped] | String), ?shipped: Hash[String, untyped]?,
      #|  ?shipped_at_last_audit: Integer?) -> void
      def initialize(loaded, at_last_audit:, shipped: nil, shipped_at_last_audit: nil)
        @loaded = loaded
        @at_last_audit = at_last_audit
        @shipped = shipped
        @shipped_at_last_audit = shipped_at_last_audit
        freeze
      end

      # The request's part stating the bytes, in a named unit, with the change since the last audit and how to weigh
      # them.
      #: () -> RequestPart
      def part
        why = Prompts.text("assess-every-member/weigh-the-bytes-every-session-loads")
        shown = { "unit" => "bytes", **@loaded, **since, **shipped, "why" => why }
        RequestPart.new(shown: { PART => shown }, slots: {})
      end

      private

      # The total at the last audit and the change since, signed; or both null, with the reason there is none.
      #: () -> Hash[String, untyped]
      def since
        last = @at_last_audit
        return { "at_last_audit" => nil, "change" => nil, "no_baseline" => last } if last.is_a?(String)

        { "at_last_audit" => last, "change" => @loaded.fetch("total") - last.fetch("total") }
      end

      # The description bytes of the skills the project ships, beside their total at the last audit and the change
      # since, both null when there is none; nothing when the project ships no skill.
      #: () -> Hash[String, untyped]
      def shipped
        now = @shipped or return {}
        last = @shipped_at_last_audit
        change = last && (now.fetch("total") - last)
        { "shipped_skill_descriptions" => { **now, "at_last_audit" => last, "change" => change } }
      end
    end
  end
end
