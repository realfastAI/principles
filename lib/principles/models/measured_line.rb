# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # One line a member is measured by, and where it occurs in a line of a request. A templated line, one holding a
    # Ruby interpolation with no braces inside it or a named format placeholder, %{name}, as this tool's own prompts
    # hold, is filled in as it is printed, so it never reaches a request as its source holds it: it occurs where a
    # request line holds its fixed text, in order, with anything on that line in each one's place, the placeholder as
    # written among them. Any other line occurs where it is held as written.
    class MeasuredLine
      # A Ruby interpolation, with no braces inside it, or a named format placeholder.
      INTERPOLATION = /#\{[^{}]*\}|%\{\w+\}/

      #: String
      attr_reader :text

      # text is a member's line, stripped, as DistinctiveLines reads it.
      #: (String) -> void
      def initialize(text)
        @text = text
        @fixed = text.split(INTERPOLATION, -1).freeze #: Array[String]
        @filled = Regexp.new(@fixed.map { Regexp.escape(it) }.join("[^\n]*?")) #: Regexp
        freeze
      end

      # Whether it holds an interpolation, so its fixed text is found around what fills it.
      #: () -> bool
      def templated? = @fixed.size > 1

      # The fixed string a request line must hold to hold this line: the line itself, or its longest fixed part.
      #: () -> String
      def searched = @fixed.max_by(&:bytesize).to_s

      # Each occurrence of it in text, one line, as [start, bytes], start a byte offset, each found after the one
      # before it ends.
      #: (String) -> Array[[Integer, Integer]]
      def occurrences_in(text)
        found = [] #: Array[[Integer, Integer]]
        from = 0
        while (occurrence = templated? ? filled_in(text, from) : as_written(text, from))
          found << occurrence
          from = occurrence.sum
        end
        found
      end

      private

      # The first occurrence of the line as written in text from the byte from, as [start, bytes].
      #: (String, Integer) -> [Integer, Integer]?
      def as_written(text, from)
        start = text.byteindex(@text, from) or return nil
        [start, @text.bytesize]
      end

      # The first occurrence of its fixed parts in order in text from the byte from, anything on the line between
      # them, as [start, bytes].
      #: (String, Integer) -> [Integer, Integer]?
      def filled_in(text, from)
        match = @filled.match(text.byteslice(from..).to_s)
        return nil unless match

        start = match.pre_match.bytesize
        [from + start, match[0].to_s.bytesize]
      end
    end
  end
end
