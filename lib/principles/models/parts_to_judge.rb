# typed: strict
# frozen_string_literal: true

require_relative "member_text_read"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The parts of a full audit's request the agent judges from, which start-audit --part to_judge prints together, so
    # the agent reads them in one short run: every part its index lists but the answer to fill, saved alone; the parts
    # the index prints itself or leaves unsized, whose read waits on a scan it asks for apart; the part of each carried
    # member no fact fires on, which the agent may skip; each carried member's text, read whole only if the agent
    # judges it again; and the text of each member judged for acknowledged edits alone, which its part shows, read
    # whole only where a change could leave a line stale.
    class PartsToJudge
      # entries are the index's, each naming its part, marking the answer to fill save_alone and a carried member's
      # this_audit carries_forward, with fact_fires when a fact fires on it. left_out names the parts the index prints
      # itself or leaves unsized. member and text start the names of a member's part and of its text's.
      #: (Array[Hash[String, untyped]], left_out: Array[String], member: String, text: String) -> void
      def initialize(entries, left_out:, member:, text:)
        @entries = entries
        @left_out = left_out
        @member = member
        @text = text
        freeze
      end

      # Each part judged from, by its name, in the index's order.
      #: () -> Array[String]
      def names = @entries.map { it.fetch("part") } - skipped

      # names, as start-audit --part gives them, with every part judged from where name, which stands for them, is.
      #: (String, Array[String]) -> Array[String]
      def in_place_of(name, names) = names.flat_map { it == name ? self.names : [it] }

      private

      # The parts left out of names: the answer to fill, those left_out names, the part of each carried member no
      # fact fires on, and the text of each carried member and each judged for acknowledged edits alone, whose part
      # says when to read it whole.
      #: () -> Array[String]
      def skipped
        carried = @entries.select { it["this_audit"] == "carries_forward" }
        unfired = carried.reject { it["fact_fires"] }.map { it.fetch("part") }
        acknowledged = @entries.select { it["judge_because"] == MemberTextRead::ACKNOWLEDGED }
        texts = [*carried, *acknowledged].map { "#{@text}#{it.fetch("part").delete_prefix(@member)}" }
        [*@entries.select { it["save_alone"] }.map { it.fetch("part") }, *@left_out, *unfired, *texts]
      end
    end
  end
end
