# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "../data/request_logging_folder"
require_relative "../data/project_files"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The one guard every request-logging command shares: git must confirm it ignores the folder and every file in it,
    # since a logged request holds the session's whole working context and must never be committed.
    class RequestLoggingGuard
      FOLDER = Data::RequestLoggingFolder
      # The paths each command checks git ignores, beside every file already in the folder.
      GUARDED = [FOLDER::IGNORE, FOLDER::SETTINGS, "#{FOLDER::REQUESTS}/"].freeze #: Array[String]

      #: (Data::RequestLoggingFolder, Data::ProjectFiles) -> void
      def initialize(folder, files)
        @folder = folder
        @files = files
        freeze
      end

      # Refuses while the folder exists unguarded: its .gitignore gone, or git not ignoring every path there. Every
      # read of the folder asks this first, since a logged request git does not ignore can be committed.
      #: () -> void
      def refuse_while_unguarded
        refusal = unguarded_refusal
        raise refusal if refusal
      end

      # The refusal every read of the folder gives while it exists unguarded, or nil while git ignores it or it is
      # not there; for a read that carries on without the logged requests, such as a full audit's request.
      #: () -> Error?
      def unguarded_refusal
        return unless @folder.exist?
        return unguarded unless @folder.holds?(FOLDER::IGNORE)

        not_ignored unless ignored?
      end

      # Removes what turning logging on wrote, and the folder when it made it, then refuses, unless git confirms it
      # ignores the folder.
      #: (Array[String], bool) -> void
      def refuse_unignored(written, created)
        return if ignored?

        written.each { |name| @folder.remove(name) }
        @folder.remove_if_empty if created
        raise not_ignored
      end

      private

      # Whether git confirms it ignores the folder's own paths, and tracks no file in it and ignores every other, from
      # one ask about the folder, so the answer costs the same however many requests it holds.
      #: () -> bool
      def ignored?
        paths = GUARDED.map { |name| @folder.relative(name) }
        ignored = @files.ignored_paths(paths)
        !ignored.nil? && (paths - ignored).empty? && @files.unignored_under(FOLDER::FOLDER)&.empty? == true
      end

      #: () -> Error
      def unguarded
        Error.new("request_logging_unguarded",
                  "#{@folder.relative(FOLDER::IGNORE)} is missing, so git may not ignore the logged requests beside it",
                  "A logged request holds the session's whole working context, so it must never reach git. Restore " \
                  "#{@folder.relative(FOLDER::IGNORE)} holding the one line *, then run this again.")
      end

      #: () -> Error
      def not_ignored
        Error.new("request_logging_not_ignored",
                  "git does not confirm that it ignores #{FOLDER::FOLDER}/, so logged requests there could be " \
                  "committed",
                  "A logged request holds the session's whole working context, so it must never reach git. Make this " \
                  "project a git repository with git init if it is not one. If git tracks a file under " \
                  "#{FOLDER::FOLDER}/, stop tracking it with git rm -r --cached #{FOLDER::FOLDER}. Then run this " \
                  "command again.")
      end
    end
  end
end
