# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "../prose_list"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The files, and the files their links lead to, that differ from HEAD or are not yet committed, as ProjectHistory
    # found them for a write-up or an audit's members, and the refusal each gives while there are any.
    class UncommittedFiles
      # An existing assessment keeps its prepared answer while these whole files are brought back to a commit.
      ASSESSMENT_REPAIR = "An audit requires the whole map and member files to be committed, even when an edit " \
                          "is outside a judged passage.\nCommit the intended changes in the named files, then retry " \
                          "the same answer unchanged. If that retry is refused as stale, follow its repair to " \
                          "start a new audit."

      # Why an audit that cannot start must have its files committed, which opens its repair.
      WHY_COMMITTED = "An audit assesses the map and members as committed, so its record can name the commit it " \
                      "began from."
      # What an audit's repair says before the command that starts it again.
      START_AGAIN = "Commit them, then start it again"

      # The repair of an audit that cannot start, command being the call to make again once the files are committed.
      #: (String) -> String
      def self.repair_starting_again_with(command) = "#{WHY_COMMITTED}\n#{START_AGAIN}: #{command}"

      #: (Array[String]) -> void
      def initialize(paths)
        @paths = paths
        freeze
      end

      # Refuses the write-up at path while it, or a file its links lead to, differs from HEAD: the record is committed
      # pointing at it, so a fresh clone would find nothing there.
      #: (String) -> void
      def refuse_write_up(path)
        return if @paths.empty?

        linked = @paths - [path]
        raise Error.new("uncommitted_files",
                        "The write-up at #{path} differs from the last commit" +
                        (linked.empty? ? "" : ", through #{linked.join(", ")}"),
                        "The record will point at the write-up as committed.\n" \
                        "Commit the write-up, then submit the same answer again.")
      end

      # Refuses an audit while any file holding a map or member it judges differs from HEAD, wherever in it the edit is:
      # ids are the principles whose files do, asked every principle it is of, and member_ids the members it is asked
      # about, none for a full audit.
      #: (Array[String], asked: Array[String], member_ids: Array[String]) -> void
      def refuse_audit(ids, asked:, member_ids:)
        return if @paths.empty?

        again = Error::RepairCommand.new(purpose: START_AGAIN, command: "start-audit", values: asked,
                                         options: member_ids.flat_map { ["--member", it] })
        raise Error.new("uncommitted_files",
                        "Files that hold the map or a member of #{ProseList.new(ids)} differ from the last commit: " \
                        "#{@paths.join(", ")}", WHY_COMMITTED).ending_with([again])
      end
    end
  end
end
