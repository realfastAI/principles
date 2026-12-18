# typed: strict
# frozen_string_literal: true

require "time"
require_relative "answer_phase"
require_relative "../models/assessment_left_as_printed"
require_relative "../models/audit"
require_relative "../models/carried_unless_judged"
require_relative "../models/new_findings"
require_relative "../models/request_id"
require_relative "../models/unchecked_members"
require_relative "../models/undecided_findings"
require_relative "../models/uncommitted_files"
require_relative "audit_completion"
require_relative "full_audit_request"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # A full audit's assessment, which submit-answer and show-answer-check hand over: this tool checks the request
    # it answers and each member's assessment, then completes an audit with no findings or asks for the correction
    # of its findings.
    class Assessment < AnswerPhase
      # An assessment that opens no correction completes the audit with no finding, and so no fix that changed another
      # principle's members: its short result holds every next step.
      # @override
      #: (untyped) -> bool
      def short_submit?(output) = output.correction_to_fill.nil?

      # The result of answering an assessment request, which checked_request found unchanged, with the prior findings
      # it listed, and the record change it makes, not yet written.
      # @override
      #: (Models::SubmittedAnswer) -> [untyped, Array[Models::AuditRecord]]
      def answered(submitted)
        response = Models::CarriedUnlessJudged.read(submitted.response)
        prior = submitted.prior_findings
        audit = audit_now(submitted.request_id.principle_id)
        basis = Models::AssessmentBasis.new(response.fetch("basis"))
        judged_against = record_judged_against(audit)
        basis.printed_after.refusing_stale_first(audit.id, @audit_records.find(audit.id)) do
          judged_assessment(response, audit, prior, judged_against, basis)
        end
      end

      # The prior findings the request an answer's head names listed, refused when that request, given the head's
      # basis, no longer matches the project, before the rest of the answer's shape is read: checked here alone, since
      # its template prints placeholders this release's schema could otherwise refuse first.
      #: (Models::RequestId, Hash[String, untyped]) -> Models::PriorFindings
      def checked_request(request_id, head)
        audit = audit_now(request_id.principle_id)
        basis = Models::AssessmentBasis.new(head.fetch("basis"))
        prior = prior_unless_stale(request_id, audit, basis)
        principle_history(audit.id).confirm_current_id_since(basis.base)
        prior
      end

      # The refusals an answer meets before its shape: first a check_result on a member with no check, which the
      # shape would refuse as lacking its command, then any phase's, whose template is read first, as before,
      # then a judgement left as its template printed it, named with the shape's problems, so one refusal names both.
      #: (Models::RequestId) -> Array[Models::RefusalBeforeShape]
      def before_shape(request_id)
        any_phase = super
        [Models::UncheckedMembers.new(@principles.find(request_id.principle_id).members), *any_phase,
         Models::AssessmentLeftAsPrinted.new]
      end

      # Each prior finding whose write-up pointer the answer drops with null, with the pointer it had, as the
      # decisions on the prior findings, once checked, say.
      # @override
      #: (Models::SubmittedAnswer) -> Array[Hash[String, untyped]]
      def pointers_dropped(submitted) = decided(submitted).changed.fetch("pointers_dropped")

      # Each finding the answer raises, by id with its problem in brief, once the answer is checked.
      # @override
      #: (Models::SubmittedAnswer) -> Array[Hash[String, untyped]]
      def raised_findings(submitted) = Models::NewFindings.new(submitted.response.fetch("findings", [])).in_brief

      # How many carried assessments the answer keeps as last judged, a marker or a slot left as printed.
      # @override
      #: (Models::SubmittedAnswer) -> Integer
      def carried_count(submitted) = Models::CarriedUnlessJudged.count(submitted.response)

      # What the answer decides of each prior finding its request listed, in brief, once the answer is checked.
      # @override
      #: (Models::SubmittedAnswer) -> Array[Hash[String, String]]
      def decided_findings(submitted)
        response = submitted.response
        submitted.prior_findings.in_brief(response["prior_finding_decisions"], response.fetch("findings", []))
      end

      # Each check result the assessment reports, as the record it writes keeps it.
      # @override
      #: (Array[Models::AuditRecord]) -> Array[Hash[String, untyped]]
      def reported_checks(changes) = changes.flat_map { it.members.reported_checks }

      # The id of each prior finding its request listed that the answer's decisions, once checked, do not keep.
      # @override
      #: (Models::SubmittedAnswer) -> Array[String]
      def prior_findings_not_kept(submitted)
        submitted.prior_findings.listed.map { it.fetch("finding_id") } - decided(submitted).kept_ids
      end

      private

      # What the answer decided about each prior finding its request listed, once checked.
      #: (Models::SubmittedAnswer) -> Models::DecidedPriorFindings
      def decided(submitted)
        response = submitted.response
        submitted.prior_findings.decided(response["prior_finding_decisions"], response.fetch("findings", []),
                                         records: @audit_records) { |locator| snapshot(locator) }
      end

      # The prior findings the request request_id names listed, printed with basis, refused unless audit, the map and
      # members as they are now, still gives that request; a refusal names how the map changed since basis's commit,
      # when that explains it.
      #: (Models::RequestId, Models::Audit, Models::AssessmentBasis) -> Models::PriorFindings
      def prior_unless_stale(request_id, audit, basis)
        audit.check_assessment_request(request_id, basis: audited_basis(basis, audit.map),
                                                   committed: committed(basis.base, audit.map),
                                                   record: @audit_records.find(audit.id),
                                                   loads: loads_to_check(audit)) { map_at(audit.id, basis.base) }
      end

      # The map of principle_id as commit holds it, nil outside git or where it cannot be read there.
      #: (String, String?) -> Models::Principle?
      def map_at(principle_id, commit)
        commit && principle_history(principle_id).map_at(commit)
      rescue Error
        nil
      end

      # The placeholders a full audit's template printed, as start-audit --as template prints it now.
      #: (Models::RequestId) -> Hash[String, untyped]?
      def printed_placeholders(request_id)
        handed(FullAuditRequest, principle_id: request_id.principle_id).to_fill
      rescue Error => e
        # Template construction keeps the start guard, but this caller already has an answer to retry.
        raise unless e.payload.fetch("code") == "uncommitted_files"

        raise e.including("repair" => Models::UncommittedFiles::ASSESSMENT_REPAIR)
      end

      # The assessment's fields and its decisions on the prior findings checked, then the audit completed or its
      # correction asked for.
      #: (untyped, Models::Audit, Models::PriorFindings, Models::RecordJudgedAgainst, Models::AssessmentBasis)
      #|  -> [untyped, Array[Models::AuditRecord]]
      def judged_assessment(response, audit, prior, judged_against, basis)
        assessed = audit.assessment(response, judged_against, Time.now.utc.iso8601) do |locator|
          snapshot(locator)
        end
        findings = assessed.findings
        decided = prior.decided(response["prior_finding_decisions"], findings, records: @audit_records) do |locator|
          snapshot(locator)
        end
        judged_against.carried.refuse_naming_decided(response)
        correction(audit.assessed_start(basis.base, assessed, grounds(audit)), audit, findings, decided, basis)
      end

      # Completes an audit with no findings. Otherwise asks the agent to correct them. Both are refused while they leave
      # out a finding the open audit they replace has not decided yet. Each is refused once the last completed record
      # changed after the assessment's request was printed, the completion unless it writes nothing.
      #: (Models::AuditStart, Models::Audit, Array[untyped], Models::DecidedPriorFindings, Models::AssessmentBasis)
      #|  -> [untyped, Array[Models::AuditRecord]]
      def correction(start, audit, findings, decided, assessed)
        Models::UndecidedFindings.of(@audit_records.find(audit.id)).refuse_left_out(findings)
        if findings.empty?
          return handed(AuditCompletion, replacing: assessed.printed_after).completed(start, audit, [], [], decided)
        end

        correction_request(start, audit, findings, decided, assessed)
      end

      # The correction request for findings, and the open record that keeps the assessment, whose digest its basis
      # carries in place of the assessment, so the correction reads it back from the record, and keeps the
      # correction's request_id and basis, so show-open-correction prints it again.
      # It is refused before it is printed once the last completed record changed, so no fix is made for an audit
      # that cannot complete. The check results travel in the record, so the completed record keeps them.
      #: (Models::AuditStart, Models::Audit, Array[untyped], Models::DecidedPriorFindings, Models::AssessmentBasis)
      #|  -> [untyped, Array[Models::AuditRecord]]
      def correction_request(start, audit, findings, decided, assessed)
        assessed.printed_after.confirm_unchanged(audit.id, @audit_records.find(audit.id))
        record = open_record(start, audit, findings)
        basis = Models::CorrectionBasis.printed(start, findings: findings, prior: decided, revision: assessed.revision,
                                                       open_record: record)
        request = request_to_correct(basis, audit, findings)
        [request, @audit_records.changes(record.correcting(request.request_id, basis.to_h))]
      end

      # The correction request for findings, answered under an id that digests its basis and the members now.
      #: (Models::CorrectionBasis, Models::Audit, Array[untyped]) -> Views::CorrectionRequest
      def request_to_correct(basis, audit, findings)
        head = Views::AnswerHead.new(request_id: basis.request_id(audit.id, audit.now).to_s, basis: basis.to_h)
        disposition = Views::DispositionTemplate.new(Models::DispositionPlaceholders::TEMPLATE_PLACEHOLDERS,
                                                     basis.prior_decided.deferrals_raised_again)
        checks = carrier_checks(audit.map, findings.flat_map { it.fetch("member_ids") }.uniq)
        Views::CorrectionRequest.new(head: head, principle_id: audit.id, findings: findings, disposition:,
                                     carrier_checks: checks)
      end

      # The open record that keeps the assessment, and outside git what the audit began from, and the last completed
      # record, so a restarted audit still lists its prior findings, in git as outside it.
      #: (Models::AuditStart, Models::Audit, Array[untyped]) -> Models::AuditRecord
      def open_record(start, audit, findings)
        last = @audit_records.find(audit.id)&.last_completed
        raised = findings.map { |finding| finding.slice(*Models::RecordedFinding::RAISED_FIELDS) }
        handed(AuditCompletion).record(start, raised, "open", audit.now, last)
      end
    end
  end
end
