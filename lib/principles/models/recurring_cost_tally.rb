# typed: strict
# frozen_string_literal: true

require_relative "recurring_cost"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The costs counted across a window of transcripts, each by its shape.
    class RecurringCostTally
      #: () -> void
      def initialize
        @costs = {} #: Hash[String, RecurringCost]
      end

      # Counts one cost of shape at a time, made by program, or by none, as the person's own, where origin says.
      #: (String, Time, String?, RecurringCost::Origin) -> void
      def count(shape, at, program, origin)
        cost = @costs[shape]
        return cost.count_at(at, program, origin) if cost

        @costs[shape] = RecurringCost.new(shape, at, program, origin)
      end

      # Each call counted under shape, whether or not it recurred, the oldest first.
      #: (String) -> Array[RecurringCost::Call]
      def calls_of(shape) = @costs[shape]&.calls&.sort_by(&:at) || []

      # Each cost that recurred, the most often first.
      #: () -> Array[RecurringCost]
      def rows = @costs.values.select(&:recurred?).sort_by { [-it.count, it.shape] }
    end
  end
end
