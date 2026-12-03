# typed: strict
# frozen_string_literal: true

require_relative "instruction"
require_relative "prompts"
require_relative "request_part"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # How the next full audit lists the findings the last completed one fixed or resolved, and those earlier audits
    # fixed or resolved, each with why, so the agent says whether each one's kind of problem came back: whether its
    # countermeasure held.
    class FixedAtLastAndEarlierAuditsResult
      # The part this lists, by the name the request prints it under and start-audit --part takes.
      PART = "fixed_at_last_audit" #: String

      # The part listing earlier audits' fixes, read from the audit record's history in git.
      EARLIER_PART = "fixed_at_earlier_audits" #: String

      # fixes are each finding the last completed audit fixed or resolved, with its members, problem and reason;
      # earlier, each an earlier audit did that the request lists, with when that audit was, its problem and reason;
      # earlier_left_out, how many older ones it does not list.
      #: (Array[Hash[String, untyped]], ?earlier: Array[Hash[String, untyped]], ?earlier_left_out: Integer) -> void
      def initialize(fixes, earlier: [], earlier_left_out: 0)
        @fixes = fixes
        @earlier = earlier
        @earlier_left_out = earlier_left_out
        freeze
      end

      # The earlier fixes listed, under fixes, with how many older ones are left out, when any; empty when none is
      # listed. The count sits in the same part, so reading that part alone shows the list is not whole.
      #: () -> Hash[String, untyped]
      def earlier
        return {} if @earlier.empty?

        listed = { "fixes" => @earlier }
        @earlier_left_out.positive? ? listed.merge("left_out" => @earlier_left_out) : listed
      end

      # The request's part listing them, each list only when it holds any, with what to ask of each; nil when there
      # are none.
      #: () -> RequestPart?
      def part
        shown = { PART => @fixes, EARLIER_PART => earlier }.reject { |_name, fixes| fixes.empty? }
        return if shown.empty?

        ask = Prompts.text("assess-every-member/ask-whether-each-fixed-kind-came-back")
        RequestPart.new(shown: shown, slots: {},
                        instructions: [Instruction.new("fixed_at_last_audit_instruction", [[ask, true]])])
      end
    end
  end
end
