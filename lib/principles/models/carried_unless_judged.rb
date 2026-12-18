# typed: strict
# frozen_string_literal: true

require_relative "named_placeholder"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The slot a full audit's template prints for a carried member whose assessment cites an open finding: a fresh
    # assessment's fields, whose assessment says it is kept as carried unless judged again. Deciding a finding it
    # cites other than still_holds forces a fresh assessment, and the template then gives its shape. Filled, the slot
    # is the member's fresh assessment; left as printed, it is the marker carrying the last one forward.
    module CarriedUnlessJudged
      # The text the slot's assessment prints, naming the member, which leaves the carried assessment kept.
      ASSESSMENT = NamedPlaceholder.new(
        "Your own assessment of #{NamedPlaceholder::SLOT}, needed if you decide a finding it cites other than " \
        "still_holds; else kept as carried",
        before: "Your own assessment, needed if you decide a finding it cites other than still_holds; else kept " \
                "as carried"
      ) #: NamedPlaceholder

      # answer, a full audit's answer as sent, with each member_assessments slot whose assessment is left as printed
      # read as the marker {"member_id", "carried_forward": true}, keeping its check's result; the rest as sent.
      #: (untyped) -> untyped
      def self.read(answer)
        assessments = answer["member_assessments"]
        return answer unless assessments.is_a?(Array)

        answer.merge("member_assessments" => assessments.map { marker_if_left(it) })
      end

      # How many of answer's member assessments carry the last one forward, each a marker or a slot left as printed.
      #: (untyped) -> Integer
      def self.count(answer)
        assessments = read(answer)["member_assessments"]
        assessments.is_a?(Array) ? assessments.count { it.is_a?(Hash) && it["carried_forward"] == true } : 0
      end

      # assessment as the marker carrying the last one forward when its assessment is left as printed; else as sent.
      #: (untyped) -> untyped
      def self.marker_if_left(assessment)
        return assessment unless assessment.is_a?(Hash) && ASSESSMENT.left?(assessment["assessment"])

        { "member_id" => assessment["member_id"], "carried_forward" => true, **assessment.slice("check_result") }
      end
      private_class_method :marker_if_left
    end
  end
end
