# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # A correction's dispositions as its answer gives them, once checked, which show-answer-check --short names: the
    # checks themselves are Disposition's, built with the answer guide's samples this needs none of.
    class GivenDispositions
      #: (Array[Hash[String, untyped]]) -> void
      def initialize(dispositions)
        @dispositions = dispositions
        freeze
      end

      # What each decides, in brief: the finding's id and its action as the decision.
      #: () -> Array[Hash[String, String]]
      def in_brief = @dispositions.map { { "finding_id" => it.fetch("finding_id"), "decision" => it.fetch("action") } }
    end
  end
end
