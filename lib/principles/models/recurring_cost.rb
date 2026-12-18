# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # One shape of cost counted across a window of transcripts: how often it came, when last, and what made it, by
    # program. Only counts, times and names of shapes and programs are kept.
    class RecurringCost
      # The fewest times a cost must come to count as recurring.
      RECURRED = 2 #: Integer

      #: String
      attr_reader :shape
      #: Integer
      attr_reader :count
      # How many of them came in a subagent; the rest came in the main session.
      #: Integer
      attr_reader :subagents
      #: Time
      attr_reader :latest

      # A cost of shape first counted at a time, made by program, or by none, in a subagent or the main session.
      #: (String, Time, String?, subagent: bool) -> void
      def initialize(shape, at, program, subagent:)
        @shape = shape
        @count = 0 #: Integer
        @subagents = 0 #: Integer
        @latest = at #: Time
        @made_by = {} #: Hash[String, Integer]
        count_at(at, program, subagent:)
      end

      # Counts the cost once more, at a time, made by program, or by none, in a subagent or the main session.
      #: (Time, String?, subagent: bool) -> void
      def count_at(at, program, subagent:)
        @count += 1
        @subagents += 1 if subagent
        @latest = at if at > @latest
        @made_by[program] = @made_by.fetch(program, 0) + 1 if program
      end

      #: () -> bool
      def recurred? = @count >= RECURRED

      # The program each call that made it ran first, with how often, the most first; none for the person's own.
      #: () -> Array[[String, Integer]]
      def programs = @made_by.sort_by { |program, times| [-times, program] }
    end
  end
end
