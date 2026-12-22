# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # How often each principles command was refused with each code, the most first and then by name, so the same
    # refusals are always listed in the same order. Most kinds are met once, so it lists the first few and counts the
    # rest.
    class RefusalsByCommandAndCode
      # The most rows listed: a project's 190 kinds, 98 of them met once, made a summary 15 KB long on 2026-12-22.
      LISTED_AT_MOST = 10 #: Integer

      # Every row, each how many refusals, the command and the code.
      #: Array[[Integer, String, String]]
      attr_reader :rows

      # refusals are the command refused and its code, once for each refusal.
      #: (Array[[String, String]]) -> void
      def initialize(refusals)
        @rows = refusals.tally.sort_by { |(command, code), count| [-count, command, code] }
                        .map { |(command, code), count| [count, command, code] } #: Array[[Integer, String, String]]
        freeze
      end

      # The first LISTED_AT_MOST rows.
      #: () -> Array[[Integer, String, String]]
      def listed = @rows.first(LISTED_AT_MOST)

      # How many rows are past those listed.
      #: () -> Integer
      def left_out = rest.size

      # How many refusals the rows past those listed hold.
      #: () -> Integer
      def left_out_refusals = rest.sum(&:first)

      private

      #: () -> Array[[Integer, String, String]]
      def rest = @rows.drop(LISTED_AT_MOST)
    end
  end
end
