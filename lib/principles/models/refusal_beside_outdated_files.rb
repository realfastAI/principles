# typed: strict
# frozen_string_literal: true

require_relative "../error"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # A refusal an update does not clear, followed by that of files a later copy wrote, which one does: printed as the
    # first, then the update.
    class RefusalBesideOutdatedFiles < Error
      #: (Error, OutdatedCopyError) -> void
      def initialize(first, outdated)
        super(first.payload.fetch("code"), first.payload.fetch("message"), first.payload.fetch("repair"))
        including(first.payload).ending_with(first.commands)
        @first = first
        @outdated = outdated
      end

      # The first refusal, its repair ended by the update.
      #: () { (OutdatedCopyError) -> String } -> Error
      def saying_the_update(&) = @first.ending_repair_with(yield(@outdated))

      private

      #: (String, ?Array[RepairCommand]) -> Error
      def repaired(repair, commands = @commands) = RefusalBesideOutdatedFiles.new(super, @outdated)
    end
  end
end
