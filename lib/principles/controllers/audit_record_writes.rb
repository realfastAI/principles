# typed: strict
# frozen_string_literal: true

require_relative "../models/record_format_raise"
require_relative "../views/audit_record_completion_raises"
require_relative "../views/audit_record_format_fell"
require_relative "../views/audit_record_format_kept"
require_relative "../views/audit_record_format_raised"
require_relative "../views/audit_record_submit_raises"
require_relative "../views/check_to_add_raises_format"
require_relative "../views/left_out_to_report_first"
require_relative "older_copies"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # Writing the audit record changes an answer makes, and what its result says of the format each is written at,
    # since an older copy of principles may no longer read it. It is not a command: Answer hands it the changes.
    class AuditRecordWrites
      # audit_records holds the records the changes replace; accepted_checks, the prior findings, by id, whose
      # check_to_add was accepted before the answer making the changes; older_copies gives the steps that upgrade a
      # teammate's.
      #: (Models::AuditRecords, accepted_checks: Array[String], older_copies: OlderCopies) -> void
      def initialize(audit_records, accepted_checks:, older_copies:)
        @audit_records = audit_records
        @accepted_checks = accepted_checks
        @older_copies = older_copies
        freeze
      end

      # Writes each record change at the format options choose, naming each file written, beside what the result says
      # of that format.
      #: (Array[Models::AuditRecord], Hash[String, untyped]) -> [Array[String], Hash[String, String]]
      def written(changes, options)
        raises = raises_of(changes, options)
        [saved(raises, agreed: options["raise_format"] == true, keeping: options["keep_format"] == true),
         format_raised(raises).merge(format_kept(raises, options), format_fell(raises), completion_raises(raises))]
      end

      # What the check of an answer says where writing changes would be refused for a raise: the raise, and the routes
      # the refusal gives, in place of the submit command; nothing where it would not be.
      #: (Array[Models::AuditRecord]) -> Hash[String, String]
      def refused_for_a_raise(changes)
        refused = raises_of(changes, {}).find(&:locks_out?) or return {}
        routes = refused.routes(raising: "give submit-answer the same --file value with --raise-format",
                                other: "give it that value")
        @older_copies.beside(Views::AuditRecordSubmitRaises.new(refused.id, **refused.as_kept, routes:).to_h,
                             refused.read_from)
      end

      private

      # What writing each record change does to the format a copy needs to read it, as --keep-format in options makes
      # it when given.
      #: (Array[Models::AuditRecord], Hash[String, untyped]) -> Array[Models::RecordFormatRaise]
      def raises_of(changes, options)
        kept = options["keep_format"] == true
        changes.map do |change|
          raise_of = Models::RecordFormatRaise.new(@audit_records.find(change.principle_id), change,
                                                   accepted_checks: @accepted_checks)
          kept ? raise_of.kept : raise_of
        end
      end

      # What the result says where a completed record written rises above the format a copy needs to read the record
      # it replaces, counting the completed record an open one keeps: the releases that then refuse it. An open record
      # is never reported, since an older copy reads the completed record it keeps, nor is a first audit's, which
      # replaces none. Only a full audit's completion, which writes one record, adds a field that raises it;
      # acknowledging several principles' members adds none.
      #: (Array[Models::RecordFormatRaise]) -> Hash[String, String]
      def format_raised(raises)
        raised = raises.find { it.completed? && it.rises? } or return {}
        Views::AuditRecordFormatRaised.new(raised.id, **raised.to_h).to_h
      end

      # What the result says where a completed record written needs a lower format than the one it replaces. Like a
      # raise, only a full audit's completion, which writes one record, drops what needed the format.
      #: (Array[Models::RecordFormatRaise]) -> Hash[String, String]
      def format_fell(raises)
        fallen = raises.find(&:falls?) or return {}
        formats = fallen.to_h
        Views::AuditRecordFormatFell.new(fallen.id, from: formats[:from], to: formats[:to]).to_h
      end

      # What an assessment's result says where the correction it opens would, once completed as its prior finding
      # decisions stand, lock older copies out of the completed record they read: the raise and the routes its submit
      # would then name, so the agent knows before making fixes; or else where a check_to_add given there would.
      #: (Array[Models::RecordFormatRaise]) -> Hash[String, String]
      def completion_raises(raises)
        ahead = raises.filter_map(&:completion).first or return {}
        return check_raises(ahead) unless ahead.locks_out?

        routes = ahead.routes(raising: "submit the correction with --raise-format", other: "submit it")
        @older_copies.beside(Views::AuditRecordCompletionRaises.new(ahead.id, **ahead.as_kept, routes:).to_h,
                             ahead.read_from)
      end

      # What an assessment's result says where a check_to_add in the correction it opens would lock older copies out.
      #: (Models::RecordFormatRaise) -> Hash[String, String]
      def check_raises(ahead)
        raised = ahead.by_a_check_to_add or return {}
        Views::CheckToAddRaisesFormat.new(**raised).to_h
      end

      # What the result says where --keep-format in options wrote a completed record: the format it wrote, the one it
      # replaced and the oldest release that reads it, since the agent chose it for teammates on older copies. An open
      # record keeps the completed one they read, so it says nothing; acknowledging several principles' members, which
      # writes a record each, adds no field --keep-format leaves out, so it says nothing either.
      #: (Array[Models::RecordFormatRaise], Hash[String, untyped]) -> Hash[String, String]
      def format_kept(raises, options)
        completed = raises.select(&:completed?)
        kept = completed.first
        return {} unless options["keep_format"] == true && kept && completed.one?

        Views::AuditRecordFormatKept.new(kept.id, **kept.as_kept, dropped: left_out(kept)).to_h
      end

      # What the kept write says of the history it left out, or nil where it left none out.
      #: (Models::RecordFormatRaise) -> String?
      def left_out(kept)
        left_out = kept.dropped or return
        Views::LeftOutToReportFirst.new(left_out.to_s, restorable: (kept.restorable? if left_out.history?)).to_s
      end

      # Writes each record change, naming each file written, once none would lock an older copy out of a completed
      # record it reads, unless the agent agreed to that with --raise-format; a refusal writes nothing, and names the
      # flag to swap where the agent gave --keep-format, as keeping says.
      #: (Array[Models::RecordFormatRaise], agreed: bool, keeping: bool) -> Array[String]
      def saved(raises, agreed:, keeping:)
        raises.each do |raise_of|
          @older_copies.with_upgrade_steps(raise_of.read_from) { raise_of.refuse_unless(agreed:, keeping:) }
        end
        raises.map { @audit_records.save(it.written) }
      end
    end
  end
end
