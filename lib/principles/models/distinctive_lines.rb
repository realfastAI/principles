# typed: strict
# frozen_string_literal: true

require_relative "measured_line"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The lines that tell one mapped member's text apart in a request: long enough not to be common text, and held in
    # no other mapped file. A templated line is told apart by its fixed text, so its length is its longest fixed
    # part's, as MeasuredLine searches for it. A line members of two files hold, such as the header every Ruby file
    # opens with, says nothing of which of them reached a request; members of one file share its lines and keep them.
    class DistinctiveLines
      # A line shorter than this, in bytes, or a templated one whose longest fixed part is, is too common to say a
      # member reached a request.
      SHORTEST_LINE = 24

      # texts is every mapped member's path and text, as a host sends it.
      #: (Array[[String, String]]) -> void
      def initialize(texts)
        held = texts.flat_map { |path, text| long(text).map { [it, path] } }.uniq.group_by(&:first)
        @shared = held.select { |_, places| places.size > 1 }.keys.freeze #: Array[String]
        freeze
      end

      # The lines of text, one member's, it is measured by: each long line, its indentation stripped since a host may
      # re-indent, once, unless another mapped file holds it too.
      #: (String) -> Array[String]
      def of(text) = long(text) - @shared

      private

      #: (String) -> Array[String]
      def long(text) = text.lines.map(&:strip).select { MeasuredLine.new(it).searched.bytesize >= SHORTEST_LINE }.uniq
    end
  end
end
