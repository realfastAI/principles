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

      # Counts one cost of shape at a time, made by program, or by none, as the person's own, in a subagent or the
      # main session.
      #: (String, Time, String?, subagent: bool) -> void
      def count(shape, at, program, subagent:)
        cost = @costs[shape]
        return cost.count_at(at, program, subagent:) if cost

        @costs[shape] = RecurringCost.new(shape, at, program, subagent:)
      end

      # Each cost that recurred, the most often first.
      #: () -> Array[RecurringCost]
      def rows = @costs.values.select(&:recurred?).sort_by { [-it.count, it.shape] }
    end
  end
end
