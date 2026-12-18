# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # A carried member's kept assessment with the facts beside it that may mean the agent should judge it again,
    # and which of them fire, which decides whether a full audit's request prints the member whole or
    # compactly, and tells the agent what moved. Whether to judge it again stays the agent's.
    class CarriedMember
      # kept is the assessment carried forward as the request shows it, with evidence_changed and any
      # cites_open_finding_ids;
      # file_changed_outside_member says, in git, whether its file changed since the last full audit outside it, nil
      # outside git; open_elsewhere, whether another principle leaves a finding open on a member sharing its lines;
      # open_here, the ids of the findings this principle leaves open on it.
      #: (Hash[String, untyped], file_changed_outside_member: bool?, open_elsewhere: bool, open_here: Array[String])
      #|  -> void
      def initialize(kept, file_changed_outside_member:, open_elsewhere:, open_here:)
        @kept = kept
        @file_changed_outside_member = file_changed_outside_member
        @open_elsewhere = open_elsewhere
        @open_here = open_here
        freeze
      end

      # What the request lists of the member: its carried assessment with the git fact beside it, the findings this
      # principle leaves open on it, if any, and fact_fires, the facts that fire, when any does.
      #: () -> Hash[String, untyped]
      def shown
        fired = fired_facts
        { "carried_forward" => @kept.merge({ "file_changed_outside_member" => @file_changed_outside_member }.compact),
          **(@open_here.empty? ? {} : { "open_finding_ids" => @open_here }),
          **(fired.empty? ? {} : { "fact_fires" => fired }) }
      end

      # Each fact that fires, by the field the request prints it under: evidence the assessment cited changed, its
      # file changed outside it, a finding open on its lines here or elsewhere (review F1), or the assessment cites a
      # finding still open, which kept names under cites_open_finding_ids only when it cites one.
      #: () -> Array[String]
      def fired_facts
        { "evidence_changed" => @kept.fetch("evidence_changed") == true,
          "file_changed_outside_member" => @file_changed_outside_member == true,
          "open_finding_ids" => @open_here.any?, "open_findings_elsewhere" => @open_elsewhere,
          "cites_open_finding_ids" => @kept.key?("cites_open_finding_ids") }.select { |_, fires| fires }.keys
      end
    end
  end
end
