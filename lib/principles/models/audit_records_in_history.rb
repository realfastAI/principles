# typed: strict
# frozen_string_literal: true

require "json"
require "time"

require_relative "../error"
require_relative "../data/audit_files"
require_relative "audit_record"
require_relative "audit_completion"
require_relative "earlier_fixes"
require_relative "record_format"
require_relative "project_history"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Principles' audit records as a commit held them, read through ProjectHistory, never written, and the fixes
    # each earlier version of one kept.
    class AuditRecordsInHistory
      #: (Data::AuditFiles, ProjectHistory) -> void
      def initialize(files, history)
        @files = files
        @history = history
      end

      # The file id's record was in at commit, and that record, or nil when commit holds it in neither the folder
      # nor its earlier name, as outside git. It is read only at a commit an agent names; nothing walks history.
      #: (String, String) -> [String, AuditRecord]?
      def at(id, commit)
        [@files.relative(id), @files.earlier_relative(id)].each do |path|
          text = @history.at(commit).text(path) or next
          return [path, AuditRecord.new(@files.parse(id, text) { refuse_unreadable(it, path) })]
        end
        nil
      end

      # Each fix kept with a reason that a completed audit of id other than the one at last_audited_at made, as
      # {"finding_id", "audited_at", "problem", "reason"}, oldest first and once each, from every version of its
      # record git holds. A fix with no reason, as before 0.1.7, and a version this copy cannot read, deleted or a
      # later copy's, are left out without a word: an audit runs the same without them.
      #: (String, last_audited_at: String?) -> EarlierFixes
      def earlier_fixes(id, last_audited_at:)
        fixes = versions(id).flat_map { |version| fixes_in(id, version) }
        EarlierFixes.new(fixes.reject { it["audited_at"] == last_audited_at || it["reason"].to_s.strip.empty? }
                              .uniq { it.values_at("audited_at", "finding_id") }.sort_by { it["audited_at"].to_s })
      end

      # How many audits completed at or after since, told from every version of each record that a commit authored then
      # holds, each completion once however many commits kept it; a version this copy cannot read is left out.
      #: (Time) -> Integer
      def completed_since(since)
        ids = @files.ids
        @history.read_ahead(ids.map { [@files.relative(it)] })
        ids.flat_map { completions_since(it, since) }.uniq(&:identity).size
      end

      # One exact historical selection, without a routed lookup or a format stamp.
      #: (String, String) -> AuditRecord
      def parsed_history(id, text)
        file = @files.relative(id)
        fields = @files.parse(id, text) { refuse_unreadable(it, file) }
        refuse_unreadable(fields, file)
        record = AuditRecord.new(JSON.parse(JSON.generate(fields), freeze: true))
        return record if record.principle_id == id && record.completed?

        raise Error.new("invalid_audit_record", "#{file} is not a completed record of #{id}",
                        "Preserve this record and inspect its identity and status before changing an ID.", file)
      end

      private

      # Each completion a version of id's record holds, committed and completed at or after since. A commit authored
      # before since cannot hold one, so its version is not read.
      #: (String, Time) -> Array[AuditCompletion]
      def completions_since(id, since)
        path = @files.relative(id)
        @history.commits_touching([path]).filter_map do |commit|
          next if Time.iso8601(commit.fetch("authored_at")) < since

          completion = completion_in(id, path, commit.fetch("sha"))
          completion if completion&.since?(since)
        end
      end

      # The completion id's record, at path, states at commit; nil when it is open there, absent or unreadable.
      #: (String, String, String) -> AuditCompletion?
      def completion_in(id, path, commit)
        text = @history.at(commit).text(path) or return nil
        AuditCompletion.in(@files.parse(id, text))
      rescue Error
        nil
      end

      # Each commit that changed id's record, with its path there: under the folder's name, or its earlier one for a
      # record that never moved.
      #: (String) -> Array[Hash[String, String]]
      def versions(id)
        found = @history.versions_following(@files.relative(id))
        found.empty? ? @history.versions_following(@files.earlier_relative(id)) : found
      end

      # The fixes of the last completed audit version holds, each with when that audit was; none where it cannot be
      # read.
      #: (String, Hash[String, String]) -> Array[Hash[String, untyped]]
      def fixes_in(id, version)
        text = @history.at(version.fetch("sha")).text(version.fetch("path")) or return []
        completed = AuditRecord.new(@files.parse(id, text)).last_completed or return []
        completed.fixes.dated
      rescue Error
        []
      end

      # Refuses fields, a record at file the schema refused, as one a later copy wrote when its format says so, so
      # its repair is never to repair or restore a record that is not broken.
      #: (untyped, String) -> void
      def refuse_unreadable(fields, file)
        RecordFormat.new(fields).refuse_unreadable(file) if fields.is_a?(Hash)
      end
    end
  end
end
