# typed: strict
# frozen_string_literal: true

require "open3"

module Principles
  # Every file and process this tool reads or writes. data/CLAUDE.md owns the boundary.
  module Data
    # The files under one folder git tracks, deleted ones included, or does not ignore, from one git call, so a folder
    # holding many ignored files is answered without listing them.
    class UnignoredByGit
      # folder is relative to the project at root.
      #: (String, String) -> void
      def initialize(root, folder)
        @root = root
        @folder = folder
        freeze
      end

      # Each such file, relative to the project, sorted; nil when git gave no answer, outside a repository or when it
      # refuses one, which means not checked, never that every file is ignored.
      #: () -> Array[String]?
      def paths
        output, _, status = Open3.capture3("git", "-C", @root, "--literal-pathspecs", "ls-files", "--cached",
                                           "--others", "--exclude-standard", "-z", "--", @folder)
        output.split("\0").sort if status.success?
      rescue SystemCallError
        nil
      end
    end
  end
end
