# typed: strict
# frozen_string_literal: true

module Principles
  # Every file and process this tool reads or writes. data/CLAUDE.md owns the boundary.
  module Data
    # The Claude Code transcripts of one project: the folder the host keeps them in under its config folder, named
    # from the project's path, each session's transcript and its subagents' a JSONL file there. This tool only reads
    # them.
    class ClaudeCodeTranscripts
      # The folder the host names for a project at root: its path with each character that is not a letter or a
      # digit written as a dash.
      #: (String, String) -> ClaudeCodeTranscripts
      def self.of(config_folder, root) = new(File.join(config_folder, "projects", root.gsub(/[^A-Za-z0-9]/, "-")))

      #: String
      attr_reader :folder

      #: (String) -> void
      def initialize(folder)
        @folder = folder
        freeze
      end

      # Each transcript's lines, read as the block takes them, the last written first, leaving out a transcript last
      # written before since, which can hold no line after it.
      #: (Time) { (Enumerable[String]) -> void } -> void
      def each_transcript(since, &)
        written_since(since).each do |path|
          yield File.foreach(path)
        rescue SystemCallError
          next
        end
      end

      private

      #: (Time) -> Array[String]
      def written_since(since)
        Dir.glob(File.join(@folder, "**", "*.jsonl")).filter_map do |path|
          written = File.mtime(path)
          [written, path] if written >= since
        rescue SystemCallError
          nil
        end.sort.reverse.map(&:last)
      end
    end
  end
end
