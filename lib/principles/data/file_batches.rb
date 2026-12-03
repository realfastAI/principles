# typed: strict
# frozen_string_literal: true

module Principles
  # Every file and process this tool reads or writes. data/CLAUDE.md owns the boundary.
  module Data
    # File names split into batches for a command, each within a budget of bytes, so a folder holding more names than
    # the system's argument limit allows, as a busy session's captured requests do, is read in several runs.
    class FileBatches
      # A quarter of macOS's 1 MiB limit on a command's arguments and environment together, which leaves the
      # environment and the command's other arguments room.
      ARGUMENT_BUDGET = 262_144

      # Batches as wide as budget bytes, each name counting one byte more for the separator after it.
      #: (?budget: Integer) -> void
      def initialize(budget: ARGUMENT_BUDGET)
        @budget = budget
        freeze
      end

      # names, in order, in batches each within the budget; a name longer than it in a batch of its own.
      #: (Array[String]) -> Array[Array[String]]
      def of(names)
        names.slice_before(&within).to_a
      end

      private

      # Whether a name starts a new batch, the one before full without it; it counts the current batch's bytes.
      #: () -> ^(String) -> bool
      def within
        used = 0 #: Integer
        lambda do |name|
          size = name.bytesize + 1
          starts = used.positive? && used + size > @budget
          used = starts ? size : used + size
          starts
        end
      end
    end
  end
end
