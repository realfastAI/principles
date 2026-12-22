# typed: strict
# frozen_string_literal: true

require_relative "no_such_cost"
require_relative "recurring_cost"
require_relative "tool_call"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The costs counted across a window of transcripts, each by its shape.
    class RecurringCostTally
      # What the shape of a principles refusal opens with, its code following.
      REFUSED = "principles refused, code " #: String

      #: () -> void
      def initialize
        @costs = {} #: Hash[String, RecurringCost]
        @refused = {} #: Hash[String, bool]
      end

      # Counts one cost of shape at a time, made by program, or by none, as the person's own, where origin says.
      #: (String, Time, String?, RecurringCost::Origin) -> void
      def count(shape, at, program, origin)
        cost = @costs[shape]
        return cost.count_at(at, program, origin) if cost

        @costs[shape] = RecurringCost.new(shape, at, program, origin)
      end

      # Counts each refusal, by its code, that a call made where origin says was answered with; none the second time
      # that call is met, since a transcript forked from another opens with a copy of its calls.
      #: (ToolCall, Array[String], RecurringCost::Origin) -> void
      def count_refusals(call, codes, origin)
        return if codes.empty? || @refused.key?(call.id)

        @refused[call.id] = true
        codes.each { count("#{REFUSED}#{it}", call.at, call.principles, origin) }
      end

      # Each call counted under shape, whether or not it recurred, the oldest first.
      #: (String) -> Array[RecurringCost::Call]
      def calls_of(shape) = @costs[shape]&.calls&.sort_by(&:at) || []

      # Each call by program that was refused with code, the oldest first.
      #: (String, String) -> Array[RecurringCost::Call]
      def refused(program, code) = calls_of("#{REFUSED}#{code}").select { it.program == program }

      # The refusal of what was given for a shape when no call was counted under it, since being the start the window
      # was given, if any, and lines what was printed of the refusals counted, which --calls takes too.
      #: (String, lines: Array[String], ?since: String?) -> Error
      def none_counted(given, lines:, since: nil)
        NoSuchCost.new(given, counted: @costs.keys.sort + lines, since:).refusal
      end

      # Each principles refusal counted, whether or not its code recurred, with its code, the oldest first.
      #: () -> Array[[String, RecurringCost::Call]]
      def refusals
        refused = @costs.values.select { it.shape.start_with?(REFUSED) }
        refused.flat_map { |cost| cost.calls.map { [cost.shape.delete_prefix(REFUSED), it] } }
               .sort_by { it.last.at }
      end

      # Each cost that recurred, the most often first.
      #: () -> Array[RecurringCost]
      def rows = @costs.values.select(&:recurred?).sort_by { [-it.count, it.shape] }
    end
  end
end
