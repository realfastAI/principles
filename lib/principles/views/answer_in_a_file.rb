# typed: strict
# frozen_string_literal: true

require_relative "context_parts"
require_relative "invocation"
require_relative "prompts"
require_relative "shell_word"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # How to fill an answer this tool prints bare: save it to a file kept out of git, named in full, fill it
    # there with the agent's own file-edit tool, and submit that file, with the three characters JSON escapes.
    # Filling a template in a shell heredoc took a script, since prose full of quotes needed escaping for the shell
    # and for JSON.
    class AnswerInAFile
      # How a line ends on submitting the file, as an acknowledgement's and a decision's do.
      SUBMIT = "Submit that file: "
      # How a line ends on checking the file first, as an assessment's and a correction's do: the check is the one
      # place that asks to confirm a dropped write-up pointer or a deferral written up nowhere, and it ends on the
      # submit to run, with --short where its short result holds every next step.
      CHECK = "Check that file, which writes nothing and ends on the command that submits it: "

      #: (Invocation) -> void
      def initialize(invocation)
        @invocation = invocation
        freeze
      end

      # The line for a full audit's assessment, whose answer start-audit --part response_template prints bare.
      #: (String, request_id: String) -> String
      def assessment(principle_id, request_id:)
        file = assessment_file(principle_id)
        line(@invocation.in_project("start-audit", principle_id, options: ["--part", ContextParts::TEMPLATE]),
             file:, next_step: "#{CHECK}#{@invocation.check_answer(request_id, file:)}")
      end

      # What saves the answer to principle_id's full audit, after the command that prints it bare: its file, as the
      # line for the assessment names it.
      #: (String) -> String
      def save_assessment(principle_id) = saving_in(assessment_file(principle_id))

      # The line for acknowledging member_ids of principle_ids, whose answer start-audit --member --as template prints
      # bare, to save in file; its submit names --short, since an acknowledgement opens no correction.
      #: (Array[String], Array[String], request_id: String, file: String) -> String
      def acknowledgement(principle_ids, member_ids, request_id:, file:)
        named = member_ids.flat_map { ["--member", it] }
        line(@invocation.listed_in_project("start-audit", principle_ids, options: [*named, "--as", "template"]),
             file:, next_step: "#{SUBMIT}#{@invocation.submit_answer(request_id, file:, short: true)}")
      end

      # The line for a decision on principle_id's open findings, whose answer start-audit --open-findings --as template
      # prints bare.
      #: (String, request_id: String) -> String
      def open_findings(principle_id, request_id:)
        file = @invocation.answer_file(principle_id, "deciding")
        line(@invocation.in_project("start-audit", principle_id, options: %w[--open-findings --as template]),
             file:, next_step: "#{SUBMIT}#{@invocation.submit_answer(request_id, file:)}")
      end

      # The line for an open correction, whose answer show-open-correction prints bare, of which only the
      # dispositions are the agent's to fill, to save in file.
      #: (String, request_id: String, file: String) -> String
      def correction(principle_id, request_id:, file:)
        save = @invocation.in_project("show-open-correction", principle_id)
        line(save, file:, next_step: "#{CHECK}#{@invocation.check_answer(request_id, file:)}",
                   what: "only its dispositions")
      end

      private

      # The file the answer to principle_id's full audit is saved in.
      #: (String) -> String
      def assessment_file(principle_id) = @invocation.answer_file(principle_id, "assessment")

      # The line for an answer saved in file, which the printed command save prints bare, ending on next_step, the
      # sentence that checks or submits it; what is the part of it the agent fills.
      #: (String, file: String, next_step: String, ?what: String) -> String
      def line(save, file:, next_step:, what: "it")
        Prompts.text("answer-any-judgement-request/fill-the-answer-in-a-file",
                     save: "#{save} #{saving_in(file)}", what:, next_step:)
      end

      # What saves a printed answer in file, after the command that prints it.
      #: (String) -> String
      def saving_in(file) = "> #{ShellWord.new(file)}"
    end
  end
end
