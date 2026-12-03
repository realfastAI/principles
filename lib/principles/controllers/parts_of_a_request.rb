# typed: strict
# frozen_string_literal: true

require_relative "../models/part_named"
require_relative "../models/parts_to_judge"
require_relative "../views/assessment_request"
require_relative "../views/context_parts"
require_relative "../views/parts_index_result"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # The parts of one full audit's request as start-audit --part prints them, built once, with the request they are
    # parts of, which FullAuditRequest hands each read: the parts a list of names names, and those the agent judges
    # from, as Models::PartsToJudge chooses them from the index.
    class PartsOfARequest
      #: (Views::ContextParts, Views::AssessmentRequest, principle_id: String) -> void
      def initialize(parts, request, principle_id:)
        @parts = parts
        @request = request
        @id = principle_id
        freeze
      end

      # The part each of names names, every part judged from where to_judge stands, refused when the request neither
      # prints one nor leaves it out as empty.
      #: (Array[String]) -> Array[String]
      def named(names)
        standing = Views::PartsIndexResult::TO_JUDGE
        names = to_judge(index).in_place_of(standing, names) if names.include?(standing)
        names.map { Models::PartNamed.new(it, principle_id: @id, printed: @parts.printable, empty: @parts.left_out).part }
      end

      # The parts the agent judges from, chosen from entries, the index's.
      #: (Array[Hash[String, untyped]]) -> Models::PartsToJudge
      def to_judge(entries)
        Models::PartsToJudge.new(entries, left_out: [*Views::ContextParts::PRINTED_IN_THE_INDEX,
                                                     *@request.bytes_unknown.keys],
                                          member: Views::ContextParts::MEMBER, text: Views::ContextParts::TEXT)
      end

      # The index's entries, each part with its size.
      #: () -> Array[Hash[String, untyped]]
      def index = @parts.shown_together([Views::ContextParts::INDEX]).fetch(Views::ContextParts::INDEX)
    end
  end
end
