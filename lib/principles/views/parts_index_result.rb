# typed: strict
# frozen_string_literal: true

require_relative "../prose_list"
require_relative "assessment_request"
require_relative "context_parts"
require_relative "invocation"
require_relative "json_on_one_line"
require_relative "answer_in_a_file"
require_relative "shell_word"
require_relative "trimmed_instructions_note"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # start-audit --part index: a full audit's parts with how to answer the request from them, so an agent reading the
    # request in parts need not read it whole to learn how to answer it.
    class PartsIndexResult
      # The field naming the command that reads every part the agent judges from.
      READ_WITH = "read_to_judge_with" #: String

      # The part name standing for every part the agent judges from, so the index names their read short.
      TO_JUDGE = "to_judge" #: String

      # How to read the parts after the bare index: one read, the one every other step names, so the agent meets no
      # two instructions that disagree.
      READ_NEXT = "Run #{READ_WITH}: it prints this index again with every part you judge from; skipping a member " \
                  "marked carries_forward without fact_fires is fine, unless you judge it again.".freeze #: String

      # How to read any other part after the index printed with every part judged from.
      READ_HERE = "This read prints every part you judge from beside the index; read any other with part_command, " \
                  "several in a run, each after its own --part." #: String

      #: (Invocation) -> void
      def initialize(invocation)
        @invocation = invocation
        freeze
      end

      # The index of request, with the note naming the instructions it prints only in part, the command that submits
      # its answer and, as the next step, reading each part, where skipping a carried member's is the agent's choice,
      # then filling the answer the template part prints bare, which is too large to carry here, keeping each carried
      # entry, in a file the agent edits with its own tool, since escaping prose for a shell took a script; the save
      # starts its own line, so the command it ends with follows only its purpose.
      #: (Hash[String, untyped], AssessmentRequest) -> Hash[String, untyped]
      def printed(index, request)
        request_id = index.fetch("request_id")
        listed(index, request.principle_id, request.bytes_unknown)
          .merge(TrimmedInstructionsNote.new(request.trimmed_instruction_fields).to_h)
          .merge("answer_with" => @invocation.check_answer(request_id),
                 "next_action" => next_action(request, request_id))
      end

      # printed, but with read, every part the agent judges from printed together, in place of the command that reads
      # them, and a next step that names what this read leaves out.
      #: (Hash[String, untyped], AssessmentRequest, Hash[String, untyped]) -> Hash[String, untyped]
      def read_to_judge(index, request, read)
        printed(index, request).except(READ_WITH).merge(read)
                               .merge("next_action" => next_action(request, index.fetch("request_id"), read: true))
      end

      # printed, the index, while this audit's correction, correction_id, is open: its submit and how to save and fill
      # it, since the assessment it would otherwise name is answered already, and submit-answer reads the id it is
      # given before the file's.
      #: (Hash[String, untyped], String, String) -> Hash[String, untyped]
      def correcting(printed, principle_id, correction_id)
        fill = AnswerInAFile.new(@invocation).correction(principle_id, request_id: correction_id,
                                                                       file: @invocation.answer_file(principle_id,
                                                                                                     "correction"))
        whole = @invocation.in_project("start-audit", principle_id, options: ["--as", "request"])
        printed.merge("answer_with" => @invocation.check_answer(correction_id),
                      "next_action" => "This audit's correction is open: answer it, not the assessment.\n#{fill}\n" \
                                       "If submit-answer refuses that correction with stale_map or undeclared_move, " \
                                       "as the map changed during this audit, answer the assessment instead, from " \
                                       "#{whole}, giving each of the correction's findings again in its findings, " \
                                       "with the same id and problem.")
      end

      private

      # The next step: reading the parts, then filling the answer the template part prints and saving it to submit.
      # Given read, the parts judged from are printed beside the index already.
      #: (AssessmentRequest, String, ?read: bool) -> String
      def next_action(request, request_id, read: false)
        read = [read ? READ_HERE : READ_NEXT, *unscanned(request.bytes_unknown.keys, read ? "This read" : READ_WITH),
                "--as template prints the same answer long, with each slot's help. Then fill in the " \
                "response_template part"].join(" ")
        fill = AnswerInAFile.new(@invocation).assessment(request.principle_id, request_id:)
        "#{read}, #{carried(request)}.\n#{fill}"
      end

      # Why read_to_judge_with leaves out each part named, which waits on a scan of the logged requests, and to read it
      # next all the same, since it shows what reached the agent; nothing when it leaves out none.
      #: (Array[String], String) -> Array[String]
      def unscanned(names, leaving)
        return [] if names.empty?

        ["#{leaving} leaves out #{ProseList.new(names)}, whose read scans the logged requests and can take a " \
         "minute; read it next with part_command, to weigh whether each member reached the agent's context."]
      end

      # How to fill each carried member's entry: as printed, but for any check_result slot one prints.
      #: (AssessmentRequest) -> String
      def carried(request)
        kept = "leaving each carries_forward entry as printed"
        request.carried_check_to_fill? ? "#{kept} but for filling the check_result slot it prints" : kept
      end

      # The index under its request id, after the command that prints a part named after it, each entry's part as a
      # shell reads it, quoted where a shell would split or expand it, so it runs as printed; the answer's template
      # names each member by its id unquoted. One command rather than one an entry, since an entry's would repeat it
      # and cost more than reading the whole request. Each part bytes_unknown names gives why it has no bytes instead,
      # and counts for none in the total printed before the index, so an agent sees the request's size first. Each entry
      # prints compact on a line of its own, so the whole index reads from the request's first lines.
      #: (Hash[String, untyped], String, Hash[String, String]) -> Hash[String, untyped]
      def listed(index, principle_id, bytes_unknown)
        entries = index.fetch("index").map do |entry|
          part = entry.fetch("part")
          sized = bytes_unknown.key?(part) ? entry.except("bytes").merge("bytes_unknown" => bytes_unknown[part]) : entry
          JsonOnOneLine[sized.merge("part" => ShellWord.new(part).to_s)]
        end
        { "request_id" => index.fetch("request_id"),
          "part_command" => @invocation.in_project("start-audit", principle_id, options: ["--part"]),
          "total_bytes" => entries.sum { it.fetch("bytes", 0) },
          "index" => entries,
          READ_WITH => @invocation.full_audit(principle_id) }
      end
    end
  end
end
