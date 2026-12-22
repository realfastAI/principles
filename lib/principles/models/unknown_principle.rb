# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "meta_principle"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # An absent principle id, whose repair creates an ordinary map or sets up the keeping principle.
    class UnknownPrinciple
      # How the agent sees the ids there are.
      LISTING = "To see the mapped ids: #{Error::EXECUTABLE} list-principles".freeze #: String

      #: (String) -> void
      def initialize(id)
        @id = id.dup.freeze #: String
        freeze
      end

      #: () -> Error
      def refusal
        creating = if @id == MetaPrinciple::ID
                     MetaPrinciple::SET_UP
                   else
                     "To create it: #{Error::EXECUTABLE} create-principle #{@id} --description TEXT"
                   end
        Error.new("unknown_principle", "No map named #{@id}",
                  "#{creating}\n#{LISTING}")
      end

      # The same where --member is given beside several ids, so the id may be a member the agent gave after one
      # --member; creating a principle by that name is then the unlikely repair, and is not offered.
      #: () -> Error
      def refusal_beside_members
        Error.new("unknown_principle", "start-audit read #{@id} as a principle's id, and no map has it",
                  "If it is a member, give it its own flag: --member MEMBER --member MEMBER, a value with spaces in " \
                  "quotes\n#{LISTING}")
      end
    end
  end
end
