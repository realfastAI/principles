# typed: strict
# frozen_string_literal: true

require "shellwords"
require_relative "prompts"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # The packages that came with this copy, for an agent to give show-port-steps as PATH.
    class PackagesHere
      # folders are each package's full path.
      #: (Array[String]) -> void
      def initialize(folders)
        @folders = folders
        freeze
      end

      # Each folder on a line of its own, quoted for a shell; nothing when there is none.
      #: () -> String
      def to_s
        return "" if @folders.empty?

        Prompts.markdown("learn-what-a-command-does/name-the-packages-that-came-with-this-copy",
                         folders: @folders.map { "- #{Shellwords.escape(it)}" }.join("\n"))
      end
    end
  end
end
