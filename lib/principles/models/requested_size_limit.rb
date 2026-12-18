# typed: strict
# frozen_string_literal: true

require_relative "../error"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The size limit turn-on-request-logging is asked for with --max-gb: a number of GB above 0, none to take the
    # limit off, or not given.
    class RequestedSizeLimit
      BYTES_PER_GB = 1_000_000_000

      # How many bytes are asked for, or nil when no number is given.
      #: Integer?
      attr_reader :bytes

      #: (String?) -> void
      def initialize(given)
        @none = given == "none" #: bool
        @bytes = (bytes_in(given) if given && !@none) #: Integer?
        freeze
      end

      # Whether the limit is to be taken off.
      #: () -> bool
      def none? = @none

      private

      #: (String) -> Integer
      def bytes_in(given)
        bytes = (Rational(given) * BYTES_PER_GB).to_i if given.match?(/\A\d+(\.\d+)?\z/)
        return bytes if bytes&.positive?

        raise Error.new("invalid_max_gb", "--max-gb takes a number above 0, or none, not #{given.inspect}",
                        "Give how many GB this project's logged requests may take, such as --max-gb 2 or " \
                        "--max-gb 0.5, or --max-gb none to let them grow without a limit.")
      end
    end
  end
end
