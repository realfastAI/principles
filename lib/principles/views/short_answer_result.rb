# typed: strict
# frozen_string_literal: true

require_relative "problem_lines"
require_relative "visible_text"
require_relative "../prose_list"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # The --short forms of an answer's check and submit, for an agent that has audited before and reads the verdict
    # and its next step alone: show-answer-check's as lines, submit-answer's as JSON that still lists wrote.
    class ShortAnswerResult
      # The fields submit-answer --short keeps, each left out when it is an empty list, but for wrote, with stored,
      # which says not to commit the record a correction keeps open that wrote lists.
      SHORT_SUBMIT_FIELDS = %w[status code message request_id principle_id files_to_commit deferred_findings stored
                               format_raised format_kept format_fell next_action wrote].freeze #: Array[String]
      # How --short says to print again the correction's question and correction_recovery it leaves out.
      QUESTION_AGAIN = "Until you change a member, submitting this assessment again without --short prints the " \
                       "correction's question and correction_recovery again, writing nothing."

      # result is the full result --short shortens, as show-answer-check or submit-answer would print it.
      #: (Hash[String, untyped]) -> void
      def initialize(result)
        @result = result
        freeze
      end

      # show-answer-check --short: a checked answer's verdict and the files submitting it writes on one line, each
      # check result it reports, what it decides of each earlier finding and each finding it raises on a line, the
      # findings it leaves open and the map entries it claims by id, then its next_action, for an agent that reads
      # the verdict alone. left_open holds the id of each finding the record leaves open, written up or not; checks
      # each reported check's member_id and its exit_status or not_run_reason; carried how many carried assessments
      # it keeps as last judged, said once when any; decided each earlier finding's finding_id and decision, with the
      # id it is raised again as, or the action it keeps; raised each raised finding's finding_id and problem_in_brief.
      #: (left_open: Array[String], checks: Array[Hash[String, untyped]], carried: Integer,
      #|  decided: Array[Hash[String, String]], raised: Array[Hash[String, untyped]]) -> Lines
      def check_lines(left_open:, checks:, carried:, decided:, raised:)
        would_write = @result.fetch("would_write")
        writes = would_write.empty? ? "writes nothing" : "writes #{ProseList.new(would_write)}"
        lines = ["#{@result.fetch("status")}: #{writes}", *checks.map { check_line(it) }, *carried_line(carried),
                 *decided.map { decided_line(it) }, *raised.map { raised_line(it) }, *held_by_id(left_open),
                 @result.fetch("next_action")]
        Lines.new(stdout: "#{lines.join("\n")}\n", stderr: "", status: 0)
      end

      # submit-answer --short: the result's verdict, the ids and files it names, any format note and wrote, with a
      # completed audit's commit recipe cut to one line, and a correction's next_action ending on how to print its
      # question again; show-audit prints the findings it leaves out from the record.
      #: () -> Hash[String, untyped]
      def submit_fields
        kept = @result.select { |field, value| kept?(field, value) }
        if @result["correction_recovery"]
          return kept.merge("next_action" => "#{kept.fetch("next_action")}\n#{QUESTION_AGAIN}")
        end
        return kept unless @result.fetch("status") == "audit_completed"

        files = ProseList.new(@result.fetch("files_to_commit"))
        kept.merge("next_action" => "Commit #{files}, and nothing else staged, with your own message.")
      end

      private

      # Whether --short keeps field of a submit's result: one it lists, unless an empty list other than wrote.
      #: (String, untyped) -> bool
      def kept?(field, value) = SHORT_SUBMIT_FIELDS.include?(field) && (value != [] || field == "wrote")

      # One reported check result as --short names it: the exit status the answer gives, or that it did not run and
      # why, so a check never run cannot read as run.
      #: (Hash[String, untyped]) -> String
      def check_line(check)
        status = check["exit_status"]
        result = status.nil? ? "not run: #{one_line(check.fetch("not_run_reason"))}" : "exit #{status}."
        "Check of #{one_line(check.fetch("member_id"))}: #{result}"
      end

      # How many carried assessments the answer keeps as last judged, once, or nothing when it keeps none.
      #: (Integer) -> Array[String]
      def carried_line(count)
        return [] if count.zero?

        ["Keeps as last judged the carried assessments left as printed: #{count}."]
      end

      # What the answer decides of one earlier finding, as --short names it: its id and the decision, with the id it
      # is raised again as, or the action it keeps.
      #: (Hash[String, String]) -> String
      def decided_line(decision)
        as, action = decision.values_at("as", "action")
        detail = if as then " as #{one_line(as)}"
                 elsif action then ", #{action}"
                 end
        "Decides #{one_line(decision.fetch("finding_id"))}: #{decision.fetch("decision")}#{detail}."
      end

      # One raised finding as --short names it: its id and its problem in brief, each on one line, as
      # list-open-findings --lines prints them.
      #: (Hash[String, untyped]) -> String
      def raised_line(finding)
        "Raises #{one_line(finding.fetch("finding_id"))}\t#{one_line(finding.fetch("problem_in_brief"))}"
      end

      #: (String) -> String
      def one_line(text) = VisibleText.on_one_line(text).to_s

      # The lines --short gives the findings left_open names by id, said to be the principle's, since an
      # acknowledgement's submit names only those on its members, and a checked answer's map_entry_changes, each
      # member's changed fields.
      #: (Array[String]) -> Array[String]
      def held_by_id(left_open)
        changes = @result.fetch("map_entry_changes", []).map do |change|
          "Changes the #{ProseList.new(change.keys - ["member_id"])} of #{change.fetch("member_id")}."
        end
        [*("Leaves open on the principle: #{ProseList.new(left_open)}." unless left_open.empty?), *changes]
      end
    end
  end
end
