# typed: strict
# frozen_string_literal: true

require "fileutils"

module Principles
  # Every file and process this tool reads or writes. data/CLAUDE.md owns the boundary.
  module Data
    # The empty file whose presence says the person agreed that this tool may read the project's Claude Code
    # transcripts, kept in the repository's common git folder so every worktree of it shares the one answer, and
    # git never commits it (047 R11).
    class TranscriptReadingMarker
      # Where the marker lives inside the common git folder.
      NAME = "principles/transcript-reading-on" #: String

      #: String
      attr_reader :path

      #: (String) -> void
      def initialize(common_git_folder)
        @path = File.join(common_git_folder, NAME) #: String
        freeze
      end

      # Whether the person said yes.
      #: () -> bool
      def present? = File.file?(@path)

      # Records the person's yes, making the marker's folder when it is not there.
      #: () -> void
      def write
        FileUtils.mkdir_p(File.dirname(@path))
        File.write(@path, "")
      end

      # Withdraws the yes; whether there was a marker to remove.
      #: () -> bool
      def remove
        File.delete(@path)
        true
      rescue Errno::ENOENT
        false
      end
    end
  end
end
