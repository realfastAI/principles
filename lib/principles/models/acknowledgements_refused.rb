# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "../prose_list"
require_relative "acknowledgement_refusal"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The one refusal of a call to acknowledge several members, some of which cannot be: it names each of those with
    # why, and what to run for every other member, since an agent told only of the first left the rest undone.
    class AcknowledgementsRefused
      # mapped is every principle the call names, by id, with the members it asks each about; raised the refusals of
      # those that cannot be acknowledged; form the options the call chose its output by, which each printed command
      # keeps.
      #: (Hash[String, Array[String]], Array[AcknowledgementRefusal::Raised], form: Array[String]) -> void
      def initialize(mapped, raised, form:)
        @mapped = mapped
        @raised = raised
        @form = form
        refusals = raised.map(&:refusal)
        @unchanged = refusals.select(&:unchanged?) #: Array[AcknowledgementRefusal]
        # The principles whose own audit comes first: its open correction, or a full audit, which judges every member.
        @audited_first = refusals.reject(&:unchanged?)
                                 .to_h { [it.principle_id, it.open?] } #: Hash[String, bool]
        freeze
      end

      #: () -> Error
      def error
        message = "Nothing was started, since not every member named can be acknowledged: " \
                  "#{@raised.map { why(it) }.join("; ")}"
        repair, commands = all_unchanged? ? ["Nothing needs doing.", [after_an_edit]] : [nothing_needed, rest]
        Error.new("cannot_acknowledge", message, repair).ending_with(commands)
      end

      private

      # Why raised refuses its member, naming the principle, which a refusal of one unchanged member leaves out.
      #: (AcknowledgementRefusal::Raised) -> String
      def why(raised)
        refusal = raised.refusal
        return raised.message unless refusal.unchanged?

        "#{refusal.member_id}'s text is the one last judged for #{refusal.principle_id}, so there is nothing to " \
          "acknowledge"
      end

      # What to run for every member that needs something: the acknowledgements first, since each is the shorter.
      #: () -> Array[Error::RepairCommand]
      def rest = [*acknowledged_apart, *audits_first]

      #: () -> bool
      def all_unchanged? = @unchanged.size == @mapped.values.sum(&:size)

      # The whole call again, for when an edit gives it something to acknowledge.
      #: () -> Error::RepairCommand
      def after_an_edit
        purpose = "After a committed edit changes them, acknowledge them"
        acknowledging(purpose, @mapped.keys, @mapped.values.flatten.uniq)
      end

      # What needs nothing, or no words where every member refused needs something.
      #: () -> String
      def nothing_needed
        return "" if @unchanged.empty?

        "Nothing needs doing for #{@unchanged.map { "#{it.member_id} in #{it.principle_id}" }.join(", ")}."
      end

      # A command for each set of the members that can be acknowledged together.
      #: () -> Array[Error::RepairCommand]
      def acknowledged_apart
        together.map do |ids, members|
          acknowledging("To acknowledge #{ProseList.new(members)} in #{ProseList.new(ids)}", ids, members)
        end
      end

      # A command for each principle whose own audit comes first.
      #: () -> Array[Error::RepairCommand]
      def audits_first
        @audited_first.map do |id, open|
          next finishing(id) if open

          purpose = "For a full audit of #{id}, which judges #{ProseList.new(@mapped.fetch(id))}"
          Error::RepairCommand.new(purpose:, command: "start-audit", values: [id], options: ["--as", "read-to-judge"])
        end
      end

      #: (String) -> Error::RepairCommand
      def finishing(id)
        Error::RepairCommand.new(purpose: "To finish the audit of #{id} open on its correction first",
                                 command: "show-open-correction", values: [id])
      end

      #: (String, Array[String], Array[String]) -> Error::RepairCommand
      def acknowledging(purpose, ids, members)
        Error::RepairCommand.new(purpose:, command: "start-audit", values: ids,
                                 options: [*members.flat_map { ["--member", it] }, *@form])
      end

      # The members left to acknowledge, by the principles one call can name them with, in as few calls as this order
      # allows. A call asks each principle about every member it names that the principle maps, so principles are
      # joined only where that asks none about a member it refuses.
      #: () -> Hash[Array[String], Array[String]]
      def together
        left.each_with_object({}) do |(id, members), calls|
          ids = calls.keys.find { |others| askable?([*others, id], calls.fetch(others) | members) } || []
          joined = calls.delete(ids) || []
          calls[[*ids, id]] = joined | members
        end
      end

      # Whether one call can ask each of the principles ids about those of members it maps.
      #: (Array[String], Array[String]) -> bool
      def askable?(ids, members) = ids.none? { (@mapped.fetch(it) - left.fetch(it)).intersect?(members) }

      # Each principle with the members it is still to acknowledge, but those whose own audit comes first.
      #: () -> Hash[String, Array[String]]
      def left
        refused = @unchanged.map { [it.principle_id, it.member_id] }
        @mapped.reject { |id, _members| @audited_first.key?(id) }
               .to_h { |id, members| [id, members.reject { refused.include?([id, it]) }] }
               .reject { |_id, members| members.empty? }
      end
    end
  end
end
