# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "../prose_list"
require_relative "audit_record"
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
      # it; dropped, the prior findings, by id, it closes without the history its answer resolved them with, as only
      # kept leaves it out.
      #: (AuditRecord?, AuditRecord, ?dropped: Array[String]) -> void
      def initialize(stored, written, dropped: [])
        @id = written.principle_id #: String
        @from = RecordFormatRaise.read(stored) #: Integer
        @to = RecordFormatRaise.held(written.to_h) #: Integer
        # Whether an older copy reads a completed audit in the stored record, its own or the one it keeps; a first
        # audit's open record holds none, so it is never refused.
        @locks_out = !stored&.last_completed.nil? #: bool
        @stored = stored
        @written = written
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
        reach = stored&.last_completed ? reachable(stored).select { |_, at| at > from && at >= LOCKS_OUT_FROM } : {}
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

      # Refuses the write before it is made when it would raise a record holding a completed audit to a format some
      # earlier release cannot rewrite or audit, unless the agent agreed with --raise-format: a teammate on an older
      # copy would be locked out of auditing the record the commit hands them.
      #: (agreed: bool) -> void
      def refuse_unless(agreed:)
        return if agreed || !locks_out_at?(@to)

        raise Error.new("format_raise_not_agreed",
                        "This would raise #{@id}'s audit record from format #{@from} to #{@to}; principles before " \
                        "#{read_from} could no longer #{OLDER_RELEASES}. Nothing was written.",
                        routes(again: "run the same command again", other: "run it again"))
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
        RecordFormatRaise.new(@stored, completed.resolving(decided.resolved))
      end

      # Whether the write would lock older copies out of a completed audit they read, which refuse_unless refuses.
      #: () -> bool
      def locks_out? = locks_out_at?(@to)

      # The routes this write has while it would lock older copies out: agreeing with --raise-format once every copy
      # reads the new format, or else the first that keeps the format every copy reads. again says how the agent
      # gives the answer once more, and other how it gives it the other way.
      #: (again: String, other: String) -> String
      def routes(again:, other:)
        "If every copy of principles that reads this record is #{read_from} or later, " \
          "#{again} with --raise-format; if not, #{until_they_are(other)}"
      end

      # This write as --keep-format makes it: each resolved prior finding closes without the history that would raise
      # the record above its stored format, as releases before format 5 closed it. A check_to_add stays, since it is
      # the agent's answer, so refuse_unless still refuses a raise it makes.
      #: () -> RecordFormatRaise
      def kept
        return self if RecordFormat::FIELD_FORMATS.fetch(KEPT_OUT) <= @from

        RecordFormatRaise.new(@stored, @written.without_resolved_history, dropped: resolved_ids)
      end

      # What this write, as kept makes it, says of the prior findings it closes without history, and what that costs;
      # nil where it closes none.
      #: () -> String?
      def closed_without_history
        "It #{without_history("closed", @dropped)}; #{unshown(@dropped)}." unless @dropped.empty?
      end

      # The format a copy needs to read the record as stored, the format it will need once written, and, where that
      # rose, the release that first wrote it, which earlier releases refuse to rewrite or audit.
      #: () -> { from: Integer, to: Integer, release: String? }
      def to_h = { from: @from, to: @to, release: (read_from if rises?) }

      # Whether the record once written needs a later format than the record as stored.
      #: () -> bool
      def rises? = @to > @from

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

      #: (Integer) -> bool
      def locks_out_at?(format) = @locks_out && format > @from && format >= LOCKS_OUT_FROM

      # What to do while an older copy reads the record: the first route that keeps it at a format every copy reads,
      # with that format, of giving the answer the other way, as other says, with --keep-format, setting each
      # check_to_add to null, or both, which leaves out every field that raises a record. A route through
      # --keep-format ends on its cost: later audits do not show the fixes it closes without history.
      #: (String) -> String
      def until_they_are(other)
        routes = routes_keeping_format(other)
        route, fields = routes.find { !locks_out_at?(RecordFormatRaise.held(_2)) } || routes.to_a.fetch(-1)
        "#{route}, which leaves the record at format #{RecordFormatRaise.held(fields)}#{cost_of(fields)}."
      end

      # What a route writing fields costs where it leaves out the history of prior findings this write resolves:
      # later audits do not show their fixes.
      #: (Hash[String, untyped]) -> String
      def cost_of(fields)
        return "" if resolved_ids.empty? || fields.key?(KEPT_OUT)

        "; #{unshown(resolved_ids)}"
      end

      # Each route that may keep the record's format, in the order until_they_are tries them, with the fields it
      # writes: --keep-format, as other says to give the answer, naming each prior finding it closes without
      # history, setting each check_to_add to null, or both. --keep-format is offered only where the write resolves
      # a prior finding, since it leaves nothing else out.
      #: (String) -> Hash[String, Hash[String, untyped]]
      def routes_keeping_format(other)
        null = { "set each check_to_add to null" => without_checks(@written.to_h) }
        ids = resolved_ids
        return null if ids.empty?

        keep = "#{other} with --keep-format, #{without_history("closing", ids)}"
        keeping = kept.written.to_h
        { keep => keeping, **null, "#{keep}, and #{null.keys.first}" => without_checks(keeping) }
      end

      # The prior findings this write resolves, by id, whose history --keep-format leaves out.
      #: () -> Array[String]
      def resolved_ids = @written.to_h.fetch("resolved_prior_findings", []).map { it["id"] }

      # verb, such as "closing", said of the prior findings ids without their history, the one owner of that wording.
      #: (String, Array[String]) -> String
      def without_history(verb, ids) = "#{verb} #{ProseList.new(ids)} without #{ids.one? ? "its" : "their"} history"

      # What closing the prior findings ids without history costs, the one owner of that wording.
      #: (Array[String]) -> String
      def unshown(ids) = "later audits will not show #{ids.one? ? "that fix" : "those fixes"}"

      # fields with each finding's check_to_add left out.
      #: (Hash[String, untyped]) -> Hash[String, untyped]
      def without_checks(fields)
        findings = fields["findings"]
        return fields unless findings.is_a?(Array)

        fields.merge("findings" => findings.map { it.is_a?(Hash) ? it.except("check_to_add") : it })
      end
    end
  end
end
