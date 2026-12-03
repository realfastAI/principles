# typed: strict
# frozen_string_literal: true

require_relative "answer_fields"
require_relative "answer_text"
require_relative "open_finding"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The action a decision on a prior finding gives it, if any: a still_holds decision may make its finding deferred
    # or accepted, with a one-line reason, and a deferral says where it is written up, if only as null, as a
    # correction's does. PriorFindingDecision hands it the decision and how to refuse it.
    class PriorActionChange
      # The actions a still_holds decision may keep a finding open with, each with what changing to it needs.
      OPEN_ACTIONS = { "deferred" => "a reason and recorded_at, null when written up nowhere",
                       "accepted" => "a reason" }.freeze #: Hash[String, String]

      # decision is the decision as given, finding the prior finding it decides, and refuse how a refusal is raised,
      # with a reason and a repair, or nil for the decision's own.
      #: (Hash[String, untyped], OpenFinding, refuse: ^(String, String?) -> void) -> void
      def initialize(decision, finding, refuse:)
        @decision = decision
        @finding = finding
        @refuse = refuse
        @id = finding.id #: String
        freeze
      end

      # Refuses the action it gives unless a still_holds decision gives it, it is deferred or accepted and new, with
      # a one-line reason, and a deferral says where it is written up.
      #: () -> void
      def check
        action = @decision["action"] or return
        unless @decision["decision"] == "still_holds"
          @refuse.call("only still_holds may give action",
                       "Drop action from #{@id}'s decision, or decide it still_holds.")
        end
        @refuse.call("still_holds may make it only deferred or accepted", nil) unless OPEN_ACTIONS.key?(action)
        changed(action)
      end

      private

      #: (String) -> void
      def changed(action)
        already(action) if action == @finding.action
        @refuse.call("a new action needs a one-line reason", nil) unless AnswerText.new(@decision["reason"]).one_line?
        unrecorded_deferral if action == "deferred" && !@decision.key?("recorded_at")
      end

      # The template prints action for every finding, so it may be given the action its finding has: the repair
      # names both ways on, keeping it or changing it to the other (dogfood D6).
      #: (String) -> void
      def already(action)
        other, needs = OPEN_ACTIONS.find { |open, _| open != action }
        @refuse.call("it is already #{action}", "To keep #{@id} #{action}, leave action as printed or drop it; " \
                                                "to change it, give #{other} with #{needs}.")
      end

      #: () -> void
      def unrecorded_deferral
        @refuse.call("deferring it needs recorded_at, or null when it is written up nowhere",
                     "Set recorded_at to where #{@id} is written up, as #{AnswerFields::WRITE_UP_FORMS}; or to null.")
      end
    end
  end
end
