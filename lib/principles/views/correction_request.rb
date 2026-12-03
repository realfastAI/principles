# typed: strict
# frozen_string_literal: true

require_relative "answer_head"
require_relative "answer_in_a_file"
require_relative "disposition_template"
require_relative "invocation"
require_relative "prompts"
require_relative "shell_word"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # The correction request that follows an assessment with findings: one disposition for each, with a guide to
    # every disposition's shape, and what submitting the assessment stored.
    class CorrectionRequest
      # head is what the answer hands back unchanged, the request's id and the basis the correction depends on;
      # disposition is what the template starts each finding's disposition with; carrier_checks is the check for each
      # carrier kind the findings' members are in, as CarrierChecks prints them.
      #: (head: AnswerHead, principle_id: String, findings: Array[untyped], disposition: DispositionTemplate,
      #|  ?carrier_checks: Hash[String, untyped]) -> void
      def initialize(head:, principle_id:, findings:, disposition:, carrier_checks: {})
        @head = head
        @carrier_checks = carrier_checks
        @principle_id = principle_id
        @findings = findings
        @disposition = disposition
        freeze
      end

      # The id the request is answered under.
      #: () -> String
      def request_id = @head.request_id

      # The findings to dispose of, the check for each carrier their members are in, the question and a guide to every
      # disposition's shape.
      #: () -> Hash[String, untyped]
      def context
        { "principle_id" => @principle_id, "findings" => @findings,
          **({ "carrier_checks" => @carrier_checks } unless @carrier_checks.empty?),
          "question" => question,
          "answer_guide" => self.class.answer_guide(@disposition.reason) }
      end

      # What the correction asks, and, when it carries carrier checks, to read a kind's page before fixing a member
      # there, since a page command printed beside the members was skipped (019 F4).
      #: () -> String
      def question
        fix = [Prompts.text("dispose-of-each-finding/fix-or-record-each-finding"),
               Prompts.text("dispose-of-each-finding/answer-each-escape-with-a-countermeasure")].join("\n")
        return fix if @carrier_checks.empty?

        "#{fix}\n#{Prompts.text("dispose-of-each-finding/read-the-carrier-page-before-fixing")}"
      end

      # The guide to every disposition's shape, whose deferred sample's reason is reason_placeholder, the template's,
      # its slot filled for no one finding, as the guide speaks of any.
      #: (String) -> Hash[String, untyped]
      def self.answer_guide(reason_placeholder)
        Prompts.data("dispose-of-each-finding/answer-guide",
                     reason_placeholder: format(reason_placeholder, id: "this finding"))
      end

      # The answer to fill in, as show-open-correction and show-answer-check --as template print it alone: one
      # disposition for each finding, each action the placeholder that says what it may be and what each adds, so
      # both print one template; and after them the guide to every disposition's shape, which the answer hands back
      # unread, so the one call that saves the answer says what each field takes.
      #: () -> Hash[String, untyped]
      def template
        @head.leading("dispositions" => @findings.map { @disposition.for(it) },
                      "answer_guide" => self.class.answer_guide(@disposition.reason))
      end

      # The correction's answer alone, as show-answer-check --as template prints it.
      #: () -> Hash[String, untyped]
      def correction_to_fill = template

      #: (AuditResult) -> Hash[String, untyped]
      def presented_with(view)
        view.request(view.correction_request(self))
      end

      # How to save and fill the correction's answer after submitting the checked assessment, to the file named in full
      # that its submit names too, naming the command that prints it alone rather than printing it here; keep its
      # submit last.
      #: (Hash[String, untyped], Invocation, String) -> Hash[String, untyped]
      def with_correction_to_fill(acceptable, invocation, answer_file)
        assessment_id = acceptable.fetch("request_id")
        file = correction_file(invocation)
        save = "Once this answer is submitted with the last line's command, save the correction's answer it leads " \
               "to in a file kept out of git, at this full path, the same from every shell, from this command's " \
               "output: #{alone(assessment_id, answer_file, invocation)} > #{ShellWord.new(file)}\nFill only its " \
               "dispositions, and submit it: #{invocation.submit_answer(request_id, file:)}"
        acceptable.merge("correction_recovery" => recovery(invocation),
                         "next_action" => "#{save}\n#{acceptable.fetch("next_action")}")
      end

      # How to fill the correction by hand: save its answer alone, which show-open-correction prints bare from the
      # open record, to a file, fill only its dispositions there with a file-edit tool, and submit that file.
      #: (Invocation) -> String
      def to_fill_by_hand(invocation)
        AnswerInAFile.new(invocation).correction(@principle_id, request_id:, file: correction_file(invocation))
      end

      # The file the correction's answer is saved in, named by its principle and phase.
      #: (Invocation) -> String
      def correction_file(invocation) = invocation.answer_file(@principle_id, "correction")

      # What to keep while the correction is open, and the read-only command that prints its answer again from the
      # open record, in git or outside it.
      #: (Invocation) -> String
      def recovery(invocation)
        "#{Prompts.text("dispose-of-each-finding/retain-assessment-and-correction")}\n" \
          "#{invocation.in_project("show-open-correction", @principle_id)}"
      end

      # The read-only command that prints the correction's answer alone, checking the assessment request
      # assessment_request_id from assessment_file again.
      #: (String, String, Invocation) -> String
      def alone(assessment_request_id, assessment_file, invocation)
        invocation.in_project("show-answer-check", assessment_request_id,
                              options: ["--file", assessment_file, "--as", "template"])
      end

      # What submitting the assessment stored, and what submitting it again would do, so an assessment submitted
      # twice plainly replaced nothing: the open record, which keeps the assessment and, outside git, what the audit
      # began from, and which in git is never committed, since the correction completes it.
      #: () -> String
      def stored
        kept = "This audit's open record, listed under wrote when it was first written, keeps your assessment"
        again = "Submitting the same assessment again prints this same request and leaves that record as it is."
        return "#{kept} and what the audit began from. #{again}" unless @head.based_on_a_commit?

        "#{kept} until this correction completes the audit; do not commit it. #{again}"
      end
    end
  end
end
