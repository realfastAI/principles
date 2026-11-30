# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Each part of a turn opening's context with an estimate of its tokens: its share of the request's bytes, at
    # that request's own bytes a token, of the input tokens the host counted. The host counts no part's tokens, so
    # each is an estimate. Shares are rounded down and the tokens left go one each to the largest remainders, the
    # earlier part first on a tie, so the estimates sum to the host's count exactly.
    class PartTokenEstimates
      # parts each give their bytes; input_tokens is the host's count, or nil where it gave none.
      #: (Array[Hash[String, untyped]], Integer?) -> void
      def initialize(parts, input_tokens)
        @parts = parts
        @input_tokens = input_tokens
        freeze
      end

      # Each part with its estimated_tokens: null for every part where the host gave no count, or the request has no
      # bytes to share it by.
      #: () -> Array[Hash[String, untyped]]
      def to_a
        estimates = estimated
        @parts.each_with_index.map { |part, index| part.merge("estimated_tokens" => estimates&.fetch(index)) }
      end

      # The request's bytes for each token the host counted, to two places, or nil where it gave none.
      #: () -> Float?
      def bytes_per_token
        tokens = @input_tokens
        tokens&.positive? ? total.fdiv(tokens).round(2).to_f : nil
      end

      private

      #: () -> Integer
      def total = @parts.sum { it.fetch("bytes") }

      # Each part's estimate in order, by largest remainder; nil where there is nothing to share or share it by.
      #: () -> Array[Integer]?
      def estimated
        tokens = @input_tokens
        bytes = total
        return unless tokens && bytes.positive?

        shares = @parts.map { (it.fetch("bytes") * tokens).divmod(bytes) }
        raised = largest_remainders(shares, tokens - shares.sum(&:first))
        shares.each_with_index.map { |(floor, _), index| raised.include?(index) ? floor + 1 : floor }
      end

      # The indexes of the count shares, each [floor, remainder], with the largest remainders, the earlier first on
      # a tie.
      #: (Array[[Integer, Integer]], Integer) -> Array[Integer]
      def largest_remainders(shares, count)
        shares.each_index.sort_by { |index| [-shares.fetch(index).last, index] }.first(count)
      end
    end
  end
end
