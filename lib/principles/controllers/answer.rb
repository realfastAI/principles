# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../models/finding_write_ups"
require_relative "../models/pointers_not_placed"
require_relative "../models/request_id"
require_relative "../models/submitted_answer"
require_relative "../views/short_answer_result"
require_relative "acknowledgement"
require_relative "acknowledgements"
require_relative "audit_record_writes"
require_relative "correction"
require_relative "open_finding_decisions"
require_relative "assessment"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # Answering an audit's requests: this tool checks the answer against the project's files and, when the
    # audit completes, writes the committed audit record. Nothing else is stored: each request id is a
    # digest of what the request depends on, so an answer is checked against the project as it is now.
    class Answer < Command
      # The controller that answers for each phase a request id may name.
      PHASE_CONTROLLERS = {
        "assessment" => Assessment, "correction" => Correction, "acknowledgement" => Acknowledgement,
        "acknowledgements" => Acknowledgements, "deciding" => OpenFindingDecisions
      }.freeze #: Hash[String, Class[AnswerPhase]]

      #: (String, String?, Hash[String, untyped]) -> untyped
      def call(command, _id, options)
        naming_the_executable do
          case command
          when "submit-answer" then submit_answer(submitted(options), options)
          when "show-answer-check"
            next correction_to_fill(submitted(options)) if options["as"]

            check_answer(submitted(options), options.fetch("file"), short: options["short"] == true)
          else unknown(command)
          end
        end
      end

      private

      # The answer from --file, where - means it was read from stdin, to the request REQUEST_ID names, or the answer's
      # own request_id when none is given, checked against the schema for the phase that id names once its head
      # says it answers a request that still matches the project, with the prior findings a full audit's request
      # listed, which checking its head found.
      #: (Hash[String, untyped]) -> Models::SubmittedAnswer
      def submitted(options)
        sent = @project.answer(options.fetch("file"), stdin: options["stdin"], given: options["request_id"])
        request_id = sent.request_id
        prior = checked_head(request_id, sent.head)
        Models::SubmittedAnswer.new(request_id, sent.checked(phase(request_id).before_shape(request_id)), prior)
      end

      # Refuses an answer from its head alone: a record a later copy wrote is refused first, read afresh as
      # start-audit reads it, so nothing is written over one that landed mid-audit, then an answer to another
      # request, then whatever the phase checks of its request from the head alone.
      #: (Models::RequestId, Hash[String, untyped]) -> Models::PriorFindings?
      def checked_head(request_id, head)
        @audit_records.refuse_newer(request_id.principle_id, version: @tool.version)
        request_id.check_answer(head)
        phase(request_id).checked_request(request_id, head)
      end

      # Accepts the answer and writes the record changes it makes, at the lowest format they need; --keep-format
      # leaves out what would raise the stored record's format, and --raise-format agrees to a raise; --short keeps only
      # the verdict and one next step.
      #: (Models::SubmittedAnswer, Hash[String, untyped]) -> untyped
      def submit_answer(submitted, options)
        output, changes = judged(submitted)
        wrote, format = record_writes(submitted).written(changes, options)
        result = audit_result.present(output).merge(format, "wrote" => wrote)
        options["short"] ? Views::ShortAnswerResult.new(result).submit_fields : result
      end

      # What writes the record changes an answer makes.
      #: (Models::SubmittedAnswer) -> AuditRecordWrites
      def record_writes(submitted)
        accepted_checks = phase(submitted.request_id).accepted_checks(submitted)
        AuditRecordWrites.new(@audit_records, accepted_checks:, older_copies:)
      end

      # Runs every check submit-answer would, says what it would write and each fact to confirm first, such as a
      # write-up pointer it drops, writing nothing; its submit command gives answer_file, the --file value it was
      # checked from, again. An assessment with findings also gives the
      # correction's answer it leads to, to fill; --short prints instead the verdict and next_action as lines, leaving
      # that route to the submit, which prints it.
      #: (Models::SubmittedAnswer, String, short: bool) -> untyped
      def check_answer(submitted, answer_file, short:)
        output, changes = judged(submitted)
        checked = checked_result(submitted, answer_file, output, changes)
        return short_check(submitted, checked, changes) if short

        audit_result.with_correction_to_fill(checked, output, answer_file: answer_file).merge("wrote" => [])
      end

      # What submitting the answer would write, given output, the result of answering, and changes, the record
      # changes it makes, with each fact to confirm first, as show-answer-check prints it before any correction's
      # answer to fill.
      #: (Models::SubmittedAnswer, String, untyped, Array[Models::AuditRecord]) -> Hash[String, untyped]
      def checked_result(submitted, answer_file, output, changes)
        short_submit = phase(submitted.request_id).short_submit?(output)
        sound = acceptable(submitted, answer_file, changes, short_submit:)
                .merge(record_writes(submitted).refused_for_a_raise(changes))
        to_confirm(sound, submitted, changes)
      end

      # show-answer-check --short's lines for checked, naming each check result the answer reports, how many carried
      # assessments it keeps, what it decides of each earlier finding and each finding it raises.
      #: (Models::SubmittedAnswer, Hash[String, untyped], Array[Models::AuditRecord]) -> Views::Lines
      def short_check(submitted, checked, changes)
        answering = phase(submitted.request_id)
        Views::ShortAnswerResult.new(checked).check_lines(left_open: left_open(submitted, changes).ids,
                                                          checks: answering.reported_checks(changes),
                                                          carried: answering.carried_count(submitted),
                                                          decided: answering.decided_findings(submitted),
                                                          raised: answering.raised_findings(submitted))
      end

      # The acceptable result with each fact to confirm before submitting named first in its next_action: a write-up
      # pointer the answer drops, and a deferral the record changes write up nowhere.
      #: (Hash[String, untyped], Models::SubmittedAnswer, Array[Models::AuditRecord]) -> Hash[String, untyped]
      def to_confirm(acceptable, submitted, changes)
        answering = phase(submitted.request_id)
        checked = audit_result.dropping_pointers(acceptable, answering.pointers_dropped(submitted))
        audit_result.deferred_written_up_nowhere(checked, answering.deferred_written_up_nowhere(changes))
      end

      # The correction's answer an assessment with findings leads to, alone, as show-answer-check --as template prints
      # it to fill; refused for any other answer, which leads to none. Writes nothing.
      #: (Models::SubmittedAnswer) -> Hash[String, untyped]
      def correction_to_fill(submitted)
        output, = judged(submitted)
        output.correction_to_fill or
          raise Error.new("no_correction_to_fill",
                          "This answer to #{submitted.request_id} leads to no correction: --as template prints the " \
                          "correction's answer that an assessment with findings leads to.",
                          "Check it without --as template, which says what submitting it would write.")
      end

      # The answer passed every check: what submitting it would write, and its submit command, with --short when
      # short_submit.
      #: (Models::SubmittedAnswer, String, Array[Models::AuditRecord], short_submit: bool) -> Hash[String, untyped]
      def acceptable(submitted, answer_file, changes, short_submit:)
        # Only a correction's fixed dispositions claim map entries; for any other answer this is empty, read from
        # no map, and left out.
        sound = audit_result.acceptable(submitted.request_id.to_s,
                                        changes.map { |record| @audit_records.file(record.principle_id) },
                                        answer_file:, short_submit:)
        audit_result.previewing(sound, open_findings_will_print: open_findings_will_print(submitted, changes),
                                       map_entry_changes: claimed_map_entry_changes(submitted))
      end

      # Each written-up finding the record changes leave open, as list-open-findings will print its write-up, or nil
      # when there is none.
      #: (Models::SubmittedAnswer, Array[Models::AuditRecord]) -> Array[Hash[String, untyped]]?
      def open_findings_will_print(submitted, changes)
        written_up = left_open(submitted, changes).written_up
        written_up unless written_up.empty?
      end

      # The findings the record changes leave open. An assessment that raises a finding is written as an open record,
      # which keeps the last completed one's findings, so each the answer does not keep is left out: none will print
      # under its id once the audit completes.
      #: (Models::SubmittedAnswer, Array[Models::AuditRecord]) -> Models::FindingWriteUps
      def left_open(submitted, changes)
        not_kept = phase(submitted.request_id).prior_findings_not_kept(submitted)
        Models::FindingWriteUps.of(@project, changes).except(not_kept)
      end

      # What each map entry a fix in the answer claims changed, which only a correction's fixes claim.
      #: (Models::SubmittedAnswer) -> Array[Hash[String, untyped]]
      def claimed_map_entry_changes(submitted) = phase(submitted.request_id).map_entry_changes(submitted)

      # The result of answering, and each record change the answer makes, not yet written; an answer refused for one
      # pointer that finds no one place in the project is refused for every such pointer it gives.
      #: (Models::SubmittedAnswer) -> [untyped, Array[Models::AuditRecord]]
      def judged(submitted)
        phase(submitted.request_id).answered(submitted)
      rescue Error => e
        raise Models::PointersNotPlaced.new(submitted.response) { snapshot(it) }.beside(e)
      end

      # The controller of the phase request_id names, which answers for it.
      #: (Models::RequestId) -> AnswerPhase
      def phase(request_id) = handed(PHASE_CONTROLLERS.fetch(request_id.phase))
    end
  end
end
