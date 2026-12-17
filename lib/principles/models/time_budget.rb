# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The seconds a read may take, counted from when this is made.
    class TimeBudget
      # The clock it is read from unless another is given, in seconds.
      MONOTONIC = -> { Process.clock_gettime(Process::CLOCK_MONOTONIC).to_f } #: ^() -> Float

      #: (Float | Integer, ?clock: ^() -> (Float | Integer)) -> void
      def initialize(seconds, clock: MONOTONIC)
        @clock = clock
        @deadline = clock.call + seconds #: Float | Integer
        freeze
      end

      #: () -> bool
      def spent? = @clock.call >= @deadline
    end
  end
end
