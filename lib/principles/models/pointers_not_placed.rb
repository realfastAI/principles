# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "answer_place"
require_relative "locator"
require_relative "new_findings"
require_relative "prior_decision_fields"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Every pointer into the project an agent's answer gives that finds no one place there, so the refusal that stopped
    # at the first names them all, and one correction repairs them.
    class PointersNotPlaced
      # The fields of an answer that hold a pointer, or a list of them.
      FIELDS = %w[evidence problem_evidence recorded_at].freeze #: Array[String]

      # response is the whole answer; locate places a pointer in the project, refusing one that finds no one place.
      #: (Hash[String, untyped]) { (Locator) -> void } -> void
      def initialize(response, &locate)
        @response = response
        @locate = locate #: ^(Locator) -> void
        freeze
      end

      # refusal, or where it is of one of several such pointers, the refusal of them all under its code.
      #: (Error) -> Error
      def beside(refusal)
        refused_at = refusal.payload["fields"]&.first&.fetch("pointer")
        named = refused_at ? entries : []
        return refusal unless named.size > 1 && named.any? { it.fetch("pointer") == refused_at }

        Error.new(refusal.payload.fetch("code"),
                  "#{named.size} of this answer's pointers find no one place in their files",
                  "Correct each as its entry in fields says, then give the answer again.", fields: named)
      end

      private

      # What is wrong with each pointer that finds no one place, and how to repair it. The basis and a correction's
      # answer_guide are the request's own, sent back as printed, so what they point at is not the agent's to correct.
      #: () -> Array[Hash[String, String]]
      def entries
        pointers(@response.except("basis", "answer_guide"), "").filter_map { |at, reference| entry(at, reference) }
      end

      #: (String, Hash[String, untyped]) -> Hash[String, String]?
      def entry(at, reference)
        @locate.call(Locator.new(reference))
        nil
      rescue Error => e
        refused = AnswerPlace.new(at, "").refusal(e).payload
        { **refused.fetch("fields").first, "path" => reference.fetch("path"), "repair" => refused.fetch("repair") }
      end

      # Each pointer in value, with its place in the answer, value being at that place.
      #: (untyped, String) -> Array[[String, Hash[String, untyped]]]
      def pointers(value, at)
        children_of(value).flat_map do |name, child|
          place = "#{at}/#{name}"
          FIELDS.include?(name) ? given(child, place) : pointers(child, place)
        end
      end

      # What value holds, by its key or index, without a pointer or a finding left as the template printed it, which
      # gives none; the findings' own model tells that finding, wherever a list may hold it.
      #: (untyped) -> Hash[untyped, untyped]
      def children_of(value)
        case value
        when Hash then PriorDecisionFields::PLACEHOLDERS.given(value)
        when Array then NewFindings.new(value).raised_by_index
        else {}
        end
      end

      # The pointer child is, or each it lists, leaving out what names no project file, as a link does.
      #: (untyped, String) -> Array[[String, Hash[String, untyped]]]
      def given(child, place)
        listed = [[place, child]] #: Array[[String, untyped]]
        listed = child.each_with_index.map { |each, index| ["#{place}/#{index}", each] } if child.is_a?(Array)
        listed.select { |_at, each| each.is_a?(Hash) && each["path"].is_a?(String) }
      end
    end
  end
end
