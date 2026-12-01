# typed: strict
# frozen_string_literal: true

require "json"

require_relative "../error"
require_relative "../data/audit_files"
require_relative "audit_record"
require_relative "record_format"
require_relative "project_history"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Principles' audit records as a commit held them, read through ProjectHistory, never written.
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

      # Refuses fields, a record at file the schema refused, as one a later copy wrote when its format says so, so
      # its repair is never to repair or restore a record that is not broken.
      #: (untyped, String) -> void
      def refuse_unreadable(fields, file)
        RecordFormat.new(fields).refuse_unreadable(file) if fields.is_a?(Hash)
      end
    end
  end
end
