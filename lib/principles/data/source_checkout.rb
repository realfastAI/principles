# typed: strict
# frozen_string_literal: true

module Principles
  # Every file and process this tool reads or writes. data/CLAUDE.md owns the boundary.
  module Data
    # The entry point of the checkout of this tool's source that holds a folder, as a git worktree of its repository
    # is one: the nearest folder at or above it with this tool's entry point and library, or nil when none holds it.
    class SourceCheckout
      # The entry point, from a checkout's root, that a printed command runs.
      ENTRY_POINT = "exe/principles"

      # The library file beside it that makes the folder this tool's source, not another tool's exe/.
      LIBRARY = "lib/principles.rb"

      # The full path of the entry point of the checkout holding folder, or nil.
      #: (String) -> String?
      def self.entry_point_around(folder)
        directory = folder
        loop do
          return File.join(directory, ENTRY_POINT) if source?(directory)

          parent = File.dirname(directory)
          return nil if parent == directory

          directory = parent
        end
      end

      # Whether directory holds this tool's entry point and library.
      #: (String) -> bool
      def self.source?(directory) = [ENTRY_POINT, LIBRARY].all? { File.file?(File.join(directory, it)) }
      private_class_method :source?
    end
  end
end
