# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # One shape of cost counted across a window of transcripts: each call that made it, from which come how often it
    # came, when last, and what made it, by program. Only times, sides and names of shapes and programs are kept.
    class RecurringCost
      # The fewest times a cost must come to count as recurring.
      RECURRED = 2 #: Integer

      # Where a call was made, as the host marks each record: in a subagent or the main session, and in which
      # session.
      class Origin
        #: bool
        attr_reader :subagent
        #: String
        attr_reader :session

        #: (subagent: bool, session: String) -> void
        def initialize(subagent:, session:)
          @subagent = subagent
          @session = session
          freeze
        end
      end

      # One call counted under a cost: when, the program that made it, or none for the person's own, and where it
      # was made.
      class Call
        #: Time
        attr_reader :at
        #: String?
        attr_reader :program
        #: Origin
        attr_reader :origin

        #: (Time, String?, Origin) -> void
        def initialize(at, program, origin)
          @at = at
          @program = program
          @origin = origin
          freeze
        end
      end

      #: String
      attr_reader :shape
      # Each call counted, in the order counted.
      #: Array[Call]
      attr_reader :calls

      # A cost of shape first counted at a time, made by program, or by none, where origin says.
      #: (String, Time, String?, Origin) -> void
      def initialize(shape, at, program, origin)
        @shape = shape
        @calls = [] #: Array[Call]
        count_at(at, program, origin)
      end

      # Counts the cost once more, at a time, made by program, or by none, where origin says.
      #: (Time, String?, Origin) -> void
      def count_at(at, program, origin)
        @calls << Call.new(at, program, origin)
      end

      #: () -> Integer
      def count = @calls.size

      # How many of them came in a subagent; the rest came in the main session.
      #: () -> Integer
      def subagents = @calls.count { it.origin.subagent }

      #: () -> Time
      def latest = @calls.map(&:at).max || raise("a cost is counted from its first call")

      #: () -> bool
      def recurred? = count >= RECURRED

      # The program each call that made it ran first, with how often, the most first; none for the person's own.
      #: () -> Array[[String, Integer]]
      def programs = @calls.filter_map(&:program).tally.sort_by { |program, times| [-times, program] }
    end
  end
end
