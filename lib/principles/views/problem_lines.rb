# typed: strict
# frozen_string_literal: true

require_relative "member_row"
require_relative "passages_edited_beside"
require_relative "visible_text"
require_relative "invocation"
require_relative "prompts"
require_relative "problem_next_action"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # What a command prints as lines rather than JSON, and the exit status it ends with.
    Lines = Struct.new(:stdout, :stderr, :status, keyword_init: true)

    # list-member-problems --short, for a commit hook or heartbeat that acts on an exit status and short lines
    # alone: one tab-separated line per changed member on stdout, then one per plugin member no installed plugin
    # gives, then one per principle counting its members no audit has assessed, exit 3 when a changed member's row
    # or a count asks for action, and what to do next and anything an empty stdout would hide, on stderr until
    # for_an_agent moves it after the rows.
    class ProblemLines
      # The exit status that says a member's own text changed since an audit or acknowledgement assessed it, or that
      # no audit has assessed a member; 1 and 2 already mean refused and usage error.
      CHANGED = 3

      NO_MAPS = "No principle is mapped in this project, so there is nothing to check."

      #: (Invocation) -> void
      def initialize(invocation)
        @invocation = invocation
        freeze
      end

      # report is list-member-problems' JSON result: its "members", "counts" and "next_action".
      # assessed_change says whether a member an audit assessed changed, and never_assessed counts, by principle,
      # the members no audit has assessed; the model decides both, so the status follows from them alone.
      # next_action is report's next step as ProblemResult hands it, saying whether it names a command; its line
      # asking to commit first is left for for_an_agent and at_session_start to print before everything else.
      #: (Hash[String, untyped], nothing_changed: String, assessed_change: bool,
      #|  never_assessed: Hash[String, Integer], next_action: ProblemNextAction) -> Lines
      def short(report, nothing_changed:, assessed_change:, never_assessed:, next_action:)
        Lines.new(stdout: rows(report, never_assessed).map { "#{it}\n" }.join,
                  stderr: notes(report, nothing_changed, next_action).map { |note| "#{note}\n" }.join,
                  status: assessed_change || !never_assessed.empty? ? CHANGED : 0)
      end

      # short's lines, or when they are empty, one stderr line saying nothing changed among members, so an agent can
      # tell a clean project from a run that printed nothing; stdout stays empty for a trigger acting on its rows. The
      # session-start lines never carry it, since that output is spent in every session.
      #: (Lines, members: Integer) -> Lines
      def saying_nothing_changed(short, members:)
        return short unless short.stdout.empty? && short.stderr.empty?

        Lines.new(stdout: "", stderr: "Nothing changed (#{members} member#{"s" unless members == 1}).\n",
                  status: short.status)
      end

      # short's lines with stderr led by commit_first, the line asking to commit files before any audit, when given,
      # so an agent acting top-down commits before it audits, then one line saying what each last field its changed
      # members' rows end with asks for, so an agent can tell an acknowledgement from an audit, unless no row does;
      # acknowledging says whether the commands below offer an acknowledgement, else a row ending audit asks only for
      # the audit. A row waiting on an upgrade asks nothing yet, as stderr's update sentence says. Last, after the
      # commands, what a line naming a passage edited beside asks, with its principle's audit, when a row names one.
      #: (Lines, Hash[String, untyped], acknowledging: bool, ?commit_first: String?) -> Lines
      def explaining_rows(short, report, acknowledging:, commit_first: nil)
        lead = [commit_first, rows_ask(report, acknowledging)].compact
        beside = PassagesEditedBeside.of(report.fetch("members")).asks(@invocation).map { "#{it}\n" }.join
        Lines.new(stdout: short.stdout, stderr: lead.map { "#{it}\n" }.join + short.stderr + beside,
                  status: short.status)
      end

      # The line saying what each last field report's changed members' rows end with asks for, in the rows' order, but
      # a waiting row's; nil when none asks.
      #: (Hash[String, untyped], bool) -> String?
      def rows_ask(report, acknowledging)
        ending = report.fetch("members").reject { it["waiting_on_an_upgrade"] }.map { it.dig("since", "baseline") }
        asks = ending.uniq.filter_map { row_asks(it, acknowledging) }
        asks.join(" ") unless asks.empty?
      end

      # short's lines as an agent running plain --short reads them: what the rows' last fields ask for and what to do
      # next on stdout after the rows, so an agent reading stdout alone reads them, in the order a merged stream
      # shows; then, when nothing is printed, that nothing changed among report's members, on stderr; then last, a line
      # on the copy running when given, which neither counts as printed nor moves the status. The session-start
      # lines keep what to do next on stderr, since their stdout is spent in every session.
      #: (Lines, Hash[String, untyped], acknowledging: bool, ?commit_first: String?, ?last: String?) -> Lines
      def for_an_agent(short, report, acknowledging:, commit_first: nil, last: nil)
        explained = explaining_rows(short, report, acknowledging:, commit_first:)
        guided = Lines.new(stdout: explained.stdout + explained.stderr, stderr: "", status: explained.status)
        said = saying_nothing_changed(guided, members: report.fetch("counts").values.sum)
        last ? Lines.new(stdout: "#{said.stdout}#{last}\n", stderr: said.stderr, status: said.status) : said
      end

      # short's lines for a session-start hook: on stdout, changed, the lines session_start_lines gives, in place of
      # the rows and never-assessed counts, which an always-loaded carrier cannot afford; stderr led by commit_first,
      # the line asking to commit files before any audit, when given, and the status kept.
      #: (Lines, changed: Array[String], ?commit_first: String?) -> Lines
      def at_session_start(short, changed:, commit_first: nil)
        Lines.new(stdout: changed.map { "#{it}\n" }.join,
                  stderr: [*commit_first].map { "#{it}\n" }.join + short.stderr, status: short.status)
      end

      # The lines at_session_start prints: for one principle with changed audited members, a line saying how many, why
      # that matters, to act before the user's task, and the command whose output offers acknowledging them or auditing
      # again, or auditing again alone for a principle in audit_only, whose acknowledgement this history refuses; for
      # several, one line counting them, whose command lists each, so the line does not grow with their count, asking
      # only to audit them again when every one is in audit_only. Its command leaves out --project, as the hook's own
      # commands do, since a session runs in its project.
      #: (changed: Hash[String, Integer], ?audit_only: Array[String]) -> Array[String]
      def session_start_lines(changed:, audit_only: [])
        if changed.size <= 1
          return changed.map { |id, count| changed_line(id, count, audit_only: audit_only.include?(id)) }
        end

        changed_principles_line(changed.size, audit_only: (changed.keys - audit_only).empty?)
      end

      private

      # short's stdout rows: each changed member's, then each plugin member's no installed plugin gives, then each
      # principle's count of members no audit has assessed.
      #: (Hash[String, untyped], Hash[String, Integer]) -> Array[String]
      def rows(report, never_assessed)
        report.fetch("members").map { MemberRow.new(it).short } +
          report.fetch("plugin_unresolved", []).map { unresolved(it) } +
          never_assessed.map { |id, count| counted(id, count) }
      end

      # The row of a plugin member no installed plugin gives, in a changed member's fields: its principle, id, that it
      # is unresolved and why. It moves no count or exit status: a session without the plugin has nothing to act on.
      #: (Hash[String, untyped]) -> String
      def unresolved(member)
        [member.fetch("principle"), member.fetch("id"), "plugin_unresolved", member.fetch("reason")]
          .map { VisibleText.new(it).to_s }.join("\t")
      end

      # What a row whose last field names baseline asks for, in the order the rows give: for a row ending audit, to
      # acknowledge it or audit again when acknowledging, else to audit again alone.
      #: (String, bool) -> String?
      def row_asks(baseline, acknowledging)
        case baseline
        when "audit" then audit_row_asks(acknowledging)
        when "mapping_commit" then Prompts.text("report-after-a-commit/a-row-ending-mapping-commit-asks-for-an-audit")
        when "pinned" then Prompts.text("report-after-a-commit/a-row-ending-pinned-asks-for-an-audit")
        end
      end

      # What a row ending audit asks for: to acknowledge it or audit again when acknowledging, else to audit again.
      #: (bool) -> String
      def audit_row_asks(acknowledging)
        if acknowledging
          Prompts.text("report-after-a-commit/a-row-ending-audit-asks-to-acknowledge-or-audit-again")
        else
          Prompts.text("report-after-a-commit/a-row-ending-audit-asks-to-audit-again-when-nothing-is-acknowledgeable")
        end
      end

      # The session-start line on principle id's count of changed audited members, asking only to audit them again
      # when audit_only, as this history refuses their acknowledgement.
      #: (String, Integer, audit_only: bool) -> String
      def changed_line(id, count, audit_only:)
        filled = { members: "#{count} audited member#{"s" unless count == 1} of #{VisibleText.new(id)}",
                   them: count == 1 ? "it" : "them",
                   command: @invocation.without_project.in_project("list-member-problems", id) }
        if audit_only
          Prompts.text("start-a-session/audit-the-changed-members-again", **filled)
        else
          Prompts.text("start-a-session/act-on-the-changed-members", **filled)
        end
      end

      # The session-start line counting count principles with changed audited members, whose command lists each,
      # asking only to audit them again when audit_only, as this history refuses every one's acknowledgement.
      #: (Integer, audit_only: bool) -> Array[String]
      def changed_principles_line(count, audit_only:)
        filled = { count: count.to_s,
                   command: @invocation.without_project.in_project("list-member-problems", options: ["--short"]) }
        if audit_only
          [Prompts.text("start-a-session/audit-the-changed-principles-again", **filled)]
        else
          [Prompts.text("start-a-session/act-on-the-changed-principles", **filled)]
        end
      end

      # The line counting principle id's members no audit has assessed, which a reader tells from a member's row by
      # its two fields.
      #: (String, Integer) -> String
      def counted(id, count) = "#{VisibleText.new(id)}\t#{count} never assessed"

      # What the agent does next, and what an empty stdout would otherwise hide: no maps, or, in next_action,
      # each principle's members with no baseline to compare with and what gives them one, and each
      # principle waiting on an upgrade, whose members are not counted, so they leave counts empty.
      #: (Hash[String, untyped], String, ProblemNextAction) -> Array[String]
      def notes(report, nothing_changed, next_action)
        no_maps = report.fetch("counts").empty? && !report.key?("empty_maps") &&
                  !report.key?("records_waiting_on_an_upgrade")
        action = next_action.after_commit
        [(NO_MAPS if no_maps), (project_line if next_action.names_a_command?),
         (action unless action.empty? || action == nothing_changed)].compact
      end

      # The project once, before the first command stderr prints, where they run since they leave out --project,
      # and how to see the details rows leave out, such as each commit's subject; only the latter when each
      # command names --project already.
      #: () -> String
      def project_line
        return "Details: drop --short." if @invocation.named?

        "In #{@invocation.project_word} (details: drop --short):"
      end
    end
  end
end
