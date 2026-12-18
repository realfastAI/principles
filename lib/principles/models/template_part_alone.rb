# typed: strict
# frozen_string_literal: true

require_relative "../error"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The parts start-audit --part names, where one is the answer to fill, which prints bare to save as it stands, so
    # no other part prints beside it. Asked for beside others, it is refused with a call for each, ready to run, so
    # the agent need not work out the split; the save says it replaces any answer saved there, since following it
    # once overwrote a filled one.
    class TemplatePartAlone
      # template is the name of the answer's part; save is this tool's own text, after the template's call, that
      # saves it.
      #: (Array[String], template: String, principle_id: String, save: String) -> void
      def initialize(names, template:, principle_id:, save:)
        @names = names
        @template = template
        @id = principle_id
        @save = save
        freeze
      end

      # The names, the template once when it is the only part named, refused when it is named beside other parts.
      #: () -> Array[String]
      def names
        others = @names - [@template]
        return @names if others == @names
        return [@template] if others.empty?

        refusal = Error.new("template_beside_parts", "--part #{@template} prints the bare answer to save as it " \
                                                     "stands, so no other part prints beside it.", "")
        raise refusal.ending_with([call("To print the other parts", others.flat_map { ["--part", it] }),
                                   call("To save the answer to fill, replacing any answer saved there",
                                        ["--part", @template], usage: @save)])
      end

      private

      # The call printing what options name, for purpose.
      #: (String, Array[String], ?usage: String?) -> Error::RepairCommand
      def call(purpose, options, usage: nil)
        Error::RepairCommand.new(purpose:, command: "start-audit", values: [@id], options:, usage:)
      end
    end
  end
end
