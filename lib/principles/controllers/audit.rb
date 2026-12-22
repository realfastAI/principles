# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../models/findings_left_open"
require_relative "../models/finding_write_ups"
require_relative "../views/audit_findings"
require_relative "../views/findings_result"
require_relative "../views/open_findings_line"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # What audits left behind: show-audit prints a principle's committed record, and list-open-findings the findings
    # still open. AuditRequest starts an audit.
    class Audit < Command
      #: (String, String?, Hash[String, untyped]) -> untyped
      def call(command, id, options)
        naming_the_executable do
          case command
          when "show-audit" then shown_audit(required_id(id), findings: options["findings"])
          when "list-open-findings" then listed_open_findings(id, options)
          else unknown(command)
          end
        end
      end

      # The line report-at-session-start ends with while any finding is open, worded for the session's start, source,
      # with list-open-findings --short's words, its command leaving out --project, since a session runs in its
      # project; none while none is open.
      #: (String) -> Array[String]
      def session_start_open_findings(source)
        records = open_records(nil)
        waiting = Models::FindingsLeftOpen.of(records).waiting_at(Time.now.utc)
        not_found = Models::FindingWriteUps.of(@project, records).not_found
        Views::OpenFindingsLine.new(invocation.without_project)
                               .lines(waiting, not_found, source:)
      end

      private

      # id's committed record. With none, an id no map has is refused as show-principle refuses it, since
      # starting its audit would be refused too; a record kept after its map was removed still shows. One a
      # later copy wrote says its audits wait on an upgrade. With --findings, only its findings and those of the
      # last completed audit it keeps.
      #: (String, findings: bool?) -> Hash[String, untyped]
      def shown_audit(id, findings:)
        @principles.find(id) unless @audit_records.exist?(id)
        record = @audit_records.fetch(id)
        (findings ? findings_of(record) : record.shown).merge(older_copies.waiting_beside(id), "wrote" => [])
      end

      # The findings of record, and of the last completed record it keeps while open.
      #: (Models::AuditRecord) -> Hash[String, untyped]
      def findings_of(record)
        kept = record.open? ? record.last_completed&.shown : nil
        Views::AuditFindings.new(record.shown, kept).to_h
      end

      # The open findings in the form the options ask for: the session-start hook's one line with --short, a line each
      # with --lines, or the full list, the latter two of only the one a finding_id names when it names one.
      #: (String?, Hash[String, untyped]) -> untyped
      def listed_open_findings(id, options)
        return open_findings_line(id, options) if options["short"]

        left_open = Models::FindingsLeftOpen.of(open_records(id)).selected(id, options["finding_id"])
        options["lines"] ? open_findings_lines(left_open) : open_findings(id, left_open)
      end

      # Each finding left_open holds on a line, with whom it waits on and how long it has been open until now.
      #: (Models::FindingsLeftOpen) -> Views::Lines
      def open_findings_lines(left_open)
        Views::FindingsResult.new(invocation).lines(left_open.moving_at(Time.now.utc))
      end

      # The findings left_open holds that the last completed audit of map id, or of every map, deferred or accepted.
      # Across every map, it names each principle whose record a later copy wrote, so a list left without one that
      # cannot be read does not look whole.
      #: (String?, Models::FindingsLeftOpen) -> Hash[String, untyped]
      def open_findings(id, left_open)
        listed = Models::FindingWriteUps.new(@project, left_open.to_a).listed
        result = Views::FindingsResult.new(invocation).open(listed)
        waiting = id ? [] : @principles.ids.filter_map { older_copies.waiting_on_an_upgrade(it) }
        result = result.merge("records_waiting_on_an_upgrade" => waiting.map(&:to_h)) unless waiting.empty?
        result.merge("wrote" => [])
      end

      # The one line saying how many findings are open and how long the oldest has waited until now, and which
      # write-ups can no longer be found, or nothing when none is open, for a session-start hook,
      # worded for the session's start, startup unless --session-start names another.
      #: (String?, Hash[String, untyped]) -> Views::Lines
      def open_findings_line(id, options)
        records = open_records(id)
        waiting = Models::FindingsLeftOpen.of(records).waiting_at(Time.now.utc)
        not_found = Models::FindingWriteUps.of(@project, records).not_found
        Views::OpenFindingsLine.new(invocation, principle_id: id)
                               .short(waiting, not_found, source: options["session_start"] || "startup")
      end

      # The records whose open findings list-open-findings reads: id's, refused when a later copy wrote it in a
      # form this copy cannot read, since an empty list would say it has none; or every principle's this copy can
      # read, so one such record does not refuse the rest.
      #: (String?) -> Array[Models::AuditRecord]
      def open_records(id)
        ids = @principles.ids_of(id)
        id ? @audit_records.of(ids) : @audit_records.readable_of(ids)
      end
    end
  end
end
