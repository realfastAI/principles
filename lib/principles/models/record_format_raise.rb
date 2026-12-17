# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "audit_record"
require_relative "format_raise_routes"
require_relative "left_out_to_keep_format"
require_relative "record_format"

module Principles
  module Models
    # What writing an audit record does to the format a copy of principles needs to read it, against the completed
    # record older copies read, so a write that would lock them out of it asks first.
    class RecordFormatRaise
      # The lowest format a release still used across projects cannot rewrite or audit: every release from 0.1.2 to
      # 0.1.6 rewrites up to format 4, as each tag's RecordFormat::FIRST_RELEASES says (checked 2026-12-02 with git
      # grep on v0.1.2 and v0.1.6); formats 5 and 6 are first written by 0.1.7.
      LOCKS_OUT_FROM = 5 #: Integer

      # What a release before the one that first wrote a record's format does with it, as the refusal words it:
      # Views::AuditRecordFormatRaised::OLDER_RELEASES owns it for printed lines, worded the same, as a spec checks.
      OLDER_RELEASES = "rewrite it or start an audit on it, though 0.1.6 still shows it with show-audit, " \
                       "list-open-findings and show-principle" #: String

      # The one field --keep-format leaves out where it would raise the record: resolved prior findings' history.
      KEPT_OUT = "resolved_prior_findings" #: String

      # The principle whose record this is.
      #: String
      attr_reader :id

      # The record about to be written.
      #: AuditRecord
      attr_reader :written

      # stored is the principle's record as its file holds it, if it has one; written is the record about to replace
      # it; accepted_checks, the prior findings, by id, whose check_to_add an assessment accepted before this answer
      # gave; dropped, what the write leaves out of what its answers gave, as only kept does.
      #: (AuditRecord?, AuditRecord, ?accepted_checks: Array[String], ?dropped: LeftOutToKeepFormat?) -> void
      def initialize(stored, written, accepted_checks: [], dropped: nil)
        @id = written.principle_id #: String
        @from = RecordFormatRaise.read(stored) #: Integer
        @to = RecordFormatRaise.held(written.to_h) #: Integer
        # Whether an older copy reads a completed audit in the stored record, its own or the one it keeps; a first
        # audit's open record holds none, so it is never refused.
        @replaces_completed = !stored&.last_completed.nil? #: bool
        @stored = stored
        @written = written
        @accepted_checks = accepted_checks
        @dropped = dropped
        freeze
      end

      # The highest format a copy needs to read fields once written: its own, as a write stamps it, or that of the
      # completed record it keeps.
      #: (Hash[String, untyped]) -> Integer
      def self.held(fields) = RecordFormat.new(RecordFormat.new(fields).stamped).number

      # The format older copies read stored at, which a write raises it from: the completed record it is or keeps, since
      # an open record's own fields, such as its correction, stay outside git; the open record's where it keeps none,
      # and 1 where there is no record.
      #: (AuditRecord?) -> Integer
      def self.read(stored)
        return 1 unless stored

        held((stored.last_completed || stored).to_h)
      end

      # What an answer to the next full audit of stored's principle could add that would lock an older copy out of the
      # completed audit stored holds: the format stored is at, each field with the format it needs (resolving a prior
      # finding, where stored leaves one open, and a check_to_add), and the first release that reads the lowest; no
      # field for a principle with no completed audit; and whether --keep-format keeps the record from a raise by the
      # field it leaves out.
      #: (AuditRecord?) -> { from: Integer, reach: Hash[String, Integer], release: String?, keepable: bool }
      def self.within_reach(stored)
        from = read(stored)
        reach = stored&.last_completed ? reachable(stored).select { |_, at| locks_out_between?(from, at) } : {}
        lowest = reach.values.min
        release = RecordFormat::FIRST_RELEASES.fetch(lowest) if lowest
        { from:, reach:, release:, keepable: reach.key?(KEPT_OUT) }
      end

      # The fields an answer to the next full audit over stored can add: a check_to_add on any deferral, and the
      # resolution of a prior finding where stored leaves one open.
      #: (AuditRecord) -> Hash[String, Integer]
      def self.reachable(stored)
        fields = RecordFormat::FIELD_FORMATS.slice("resolved_prior_findings", "findings.check_to_add")
        stored.left_open.empty? ? fields.except("resolved_prior_findings") : fields
      end
      private_class_method :reachable

      # Whether raising a completed record between these formats locks out a release still used: one reads the old
      # format and not the new. Every release from 0.1.2 reads up to format 4, so no raise to one of those does.
      #: (Integer, Integer) -> bool
      def self.locks_out_between?(from, to) = to >= LOCKS_OUT_FROM && RecordFormat.first_read_later?(to, than: from)

      # Refuses the write before it is made when it would raise a record holding a completed audit to a format some
      # earlier release cannot rewrite or audit, unless the agent agreed with --raise-format: a teammate on an older
      # copy would be locked out of auditing the record the commit hands them. keeping is whether the agent gave
      # --keep-format, whose place --raise-format then takes, since both are a usage error.
      #: (agreed: bool, ?keeping: bool) -> void
      def refuse_unless(agreed:, keeping: false)
        return if agreed || !locks_out_at?(@to)

        raise Error.new("format_raise_not_agreed",
                        "This would raise #{@id}'s audit record from format #{@from} to #{@to}; principles before " \
                        "#{read_from} could no longer #{OLDER_RELEASES}. Nothing was written.",
                        routes(raising: "run the same command again with --raise-format" \
                                        "#{" in place of --keep-format" if keeping}", other: "run it again"))
      end

      # What completing this write's audit would do to the format, where the write is an open record whose correction
      # carries the prior finding decisions: the completed record keeps each prior finding kept beside those raised,
      # and each resolved one, before the correction adds its own. Nil for a completed write.
      #: () -> RecordFormatRaise?
      def completion
        correction = @written.correction or return
        decided = correction.prior_decided
        fields = @written.to_h.except("last_completed", "correction")
        completed = AuditRecord.new(fields.merge("findings" => [*fields.fetch("findings", []), *decided.kept]))
        RecordFormatRaise.new(@stored, completed.resolving(decided.resolved), accepted_checks: decided.ids_with_a_check)
      end

      # What giving a finding a check_to_add as well would do to the format, where that would lock older copies out of a
      # completed audit they read; nil where it would not.
      #: () -> { from: Integer, to: Integer, read_from: String }?
      def by_a_check_to_add
        to = RecordFormat::FIELD_FORMATS.fetch("findings.check_to_add")
        { from: @from, to:, read_from: RecordFormat::FIRST_RELEASES.fetch(to) } if locks_out_at?(to)
      end

      # Whether the write would lock older copies out of a completed audit they read, which refuse_unless refuses.
      #: () -> bool
      def locks_out? = locks_out_at?(@to)

      # The routes this write has while it would lock older copies out, by the agent's situation, as FormatRaiseRoutes
      # words them. raising says how the agent gives the answer with --raise-format, and other how it gives it the
      # other way.
      #: (raising: String, other: String) -> String
      def routes(raising:, other:)
        FormatRaiseRoutes.new(from: @from, read_from:, left_out: to_leave_out, kept: kept.written.to_h)
                         .by_situation(raising:, other:)
      end

      # This write as --keep-format makes it: each resolved prior finding closes without the history that would raise
      # the record above its stored format, as releases before format 5 closed it, and each check_to_add an accepted
      # assessment gave is left out. One in the answer being submitted stays, since the agent can set it to null, so
      # refuse_unless still refuses a raise it makes.
      #: () -> RecordFormatRaise
      def kept
        return self if RecordFormat::FIELD_FORMATS.fetch(KEPT_OUT) <= @from

        left_out = to_leave_out
        RecordFormatRaise.new(@stored, left_out.omitted_from(@written), dropped: (left_out unless left_out.none?))
      end

      # What this write, as kept makes it, leaves out of what its answers gave; nil where it leaves nothing out.
      #: LeftOutToKeepFormat?
      attr_reader :dropped

      # Whether the history this write leaves out could be added back by submitting its answers again over the record
      # it replaces: in git, which may hold that record, and where this audit fixed nothing, since a fix changes the
      # text its assessment judged.
      #: () -> bool
      def restorable?
        !@written.base_commit.nil? && @written.to_h.fetch("findings", []).none? { it["action"] == "fixed" }
      end

      # The format a copy needs to read the record as stored, the format it will need once written, and, where that
      # rose over a completed audit, the release that first wrote it, which earlier releases refuse to rewrite or
      # audit; a first audit takes no such record from an older copy.
      #: () -> { from: Integer, to: Integer, release: String? }
      def to_h = { from: @from, to: @to, release: (read_from if rises?) }

      # Whether the record once written needs a later release than the completed record it replaces did.
      #: () -> bool
      def rises? = @replaces_completed && RecordFormat.first_read_later?(@to, than: @from)

      # Whether the write completes an audit at a lower format than the completed record it replaces, which a reader
      # of the diff can take for damage. A first audit falling from its own open record is no such write.
      #: () -> bool
      def falls? = completed? && @replaces_completed && @to < @from

      # Whether the record written is a completed one, which older copies read, rather than an open one keeping it.
      #: () -> bool
      def completed? = !@written.open?

      # The format a copy needs to read the record as stored, the one it will need once written, and the oldest
      # release that reads it then, as a --keep-format write and an assessment's warning of its completion report them.
      #: () -> { from: Integer, to: Integer, read_from: String }
      def as_kept = { from: @from, to: @to, read_from: }

      # The oldest release that reads the record once written: the one that first wrote its format.
      #: () -> String
      def read_from = RecordFormat::FIRST_RELEASES.fetch(@to)

      private

      # Whether writing the record at format would lock older copies out of a completed audit they read.
      #: (Integer) -> bool
      def locks_out_at?(format) = @replaces_completed && RecordFormatRaise.locks_out_between?(@from, format)

      # What --keep-format would leave out of this write, or did where this write is already kept.
      #: () -> LeftOutToKeepFormat
      def to_leave_out
        @dropped || LeftOutToKeepFormat.new(history_of: resolved_ids, checks_of: @accepted_checks)
      end

      # The prior findings this write resolves, by id, whose history --keep-format leaves out.
      #: () -> Array[String]
      def resolved_ids = @written.to_h.fetch("resolved_prior_findings", []).map { it["id"] }
    end
  end
end
