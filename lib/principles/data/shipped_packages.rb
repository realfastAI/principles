# typed: strict
# frozen_string_literal: true

module Principles
  # Every file and process this tool reads or writes. data/CLAUDE.md owns the boundary.
  module Data
    # The packaged principles that came with this copy of the tool, each in a folder of its own.
    module ShippedPackages
      FOLDER = File.join(__dir__.to_s, "packages").freeze #: String

      # The full path of each folder holding a package, in order of name; none where this copy came with none.
      #: () -> Array[String]
      def self.folders = Dir[File.join(FOLDER, "*", "principle.json")].map { File.dirname(it) }.sort
    end
  end
end
