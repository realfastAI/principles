# typed: strict
# frozen_string_literal: true

require "fileutils"

module Principles
  # Every file and process this tool reads or writes. data/CLAUDE.md owns the boundary.
  module Data
    # The empty marker files, in this machine's temporary folder, that say which carrier kinds' practices pages a
    # session was pointed at before its first edit of that kind: a folder per session, a file per kind. They live
    # outside every project, since they are a session's state, not the project's, and go when the folder is cleared.
    class CarrierPageMarkers
      # The folder under the temporary folder that holds every session's markers.
      FOLDER = "principles-carrier-pages"

      #: (String) -> void
      def initialize(temp_directory)
        @root = File.join(temp_directory, FOLDER) #: String
        freeze
      end

      # Whether session's marker for kind is there.
      #: (String, String) -> bool
      def marked?(session, kind) = File.exist?(File.join(@root, session, kind))

      # Removes every marker of context, the one folder named so and nothing beside it; one that cannot be removed
      # stays.
      #: (String) -> void
      def forget(context)
        FileUtils.rm_rf(File.join(@root, context))
      rescue SystemCallError
        nil
      end

      # Leaves session's marker for kind, saying whether it could; a folder that cannot be written leaves none.
      #: (String, String) -> bool
      def mark(session, kind)
        folder = File.join(@root, session)
        FileUtils.mkdir_p(folder)
        File.write(File.join(folder, kind), "")
        true
      rescue SystemCallError
        false
      end
    end
  end
end
