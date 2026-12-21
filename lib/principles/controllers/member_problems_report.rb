# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "members_a_commit_changed"
require_relative "../models/member_problems"
require_relative "../models/members_in_logged_requests"
require_relative "../models/passages_edited_beside"
require_relative "../models/problem_report"
require_relative "../views/records_waiting_on_an_upgrade"
require_relative "../views/problem_result"
require_relative "../views/problem_lines"
require_relative "../views/first_audit_line"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # list-member-problems: each member of one map or every map checked against its baseline, printed as JSON, as
    # --short's lines, or for the after-commit hook through MembersACommitChanged.
    class MemberProblemsReport < Command
      #: (String, String?, Hash[String, untyped]) -> untyped
      def call(command, id, options)
        naming_the_executable do
          command == "list-member-problems" ? printed(id, options) : unknown(command)
        end
      end

      # What report-at-session-start prints of the members of problems' maps, a line each, refused while one is broken:
      # the lines --short --session-start SOURCE prints on stdout, then, in git, what gives each principle's
      # members with no baseline one. A principle whose audits wait on an upgrade has none of its members counted;
      # SessionStartReport says it waits. Outside git only an audit gives a baseline, so that line would repeat at every
      # session.
      #: (Models::ProblemReport, String) -> Array[String]
      def session_start_lines(problems, source)
        printing = invocation.without_project
        report, = member_problems(problems, waiting(nil), printing, naming_beside: false)
        lines = changed_lines(Views::ProblemLines.new(printing), problems)
        lines + not_checked_lines(problems, report, printing, source)
      end

      private

      # The session-start lines, through view, on each principle of problems with changed audited members, asking only
      # for the audit where this history refuses their acknowledgement.
      #: (Views::ProblemLines, Models::ProblemReport) -> Array[String]
      def changed_lines(view, problems)
        view.session_start_lines(changed: problems.assessed_changes, audit_only: problems.only_an_audit_judges)
      end

      # The session-start lines on members this check cannot judge yet, after those counting the changed ones: what
      # gives members with no baseline one, then, worded for the session's source, the line asking for one subagent, or
      # under Pi its extension's tool, to run a first full audit while any principle awaits one.
      #: (Models::ProblemReport, Hash[String, untyped], Views::Invocation, String) -> Array[String]
      def not_checked_lines(problems, report, printing, source)
        no_baseline_lines(problems, report, printing) +
          Views::FirstAuditLine.new(printing, pi_tool: @tool.runs_from.reports_run_by_pi_extension?)
                               .lines(problems.awaiting_first_audit.length, source)
      end

      # list-member-problems' JSON result, or with --short its lines for a trigger, or with --hook-event the
      # after-commit hook's JSON, which MembersACommitChanged prints.
      #: (String?, Hash[String, untyped]) -> untyped
      def printed(id, options)
        if (event = options["hook_event"])
          return handed(MembersACommitChanged, report: -> { checked_report(id) })
                 .printed(after: options.fetch("commits_after"), event: event)
        end

        unless options["short"]
          return Views::ProblemResult.new(invocation).listed(checked_report(id), history: options.key?("history"))
                                     .merge("wrote" => [])
        end

        short(id, session_start: options["session_start"], named: options.key?("project"))
      end

      # list-member-problems --short's lines for map id, or every map, and the exit status they end with; with
      # --session-start, a count and command per principle in place of the rows. Without it, the line saying the plugin
      # was updated while the copy running ran comes last, since a session that never restarts hears it only here.
      # session_start is the source --session-start names, or nil without it. named says whether the run was given
      # --project, which its commands then name; else its stderr names the project once and they leave it
      # out.
      #: (String?, session_start: String?, named: bool) -> Views::Lines
      def short(id, session_start:, named:)
        printing = named ? invocation : invocation.without_project
        problems, (report, next_action) = checked(id, printing)
        view = Views::ProblemLines.new(printing)
        lines = view.short(report, nothing_changed: Views::ProblemResult::NOTHING_CHANGED,
                                   assessed_change: problems.assessed_change?,
                                   never_assessed: problems.never_assessed, next_action:)
        commit_first = next_action.commit_first
        return view.at_session_start(lines, changed: changed_lines(view, problems), commit_first:) if session_start

        view.for_an_agent(lines, report, acknowledging: next_action.acknowledges?, commit_first:,
                                         last: older_copies.newer_installed)
      end

      # list-member-problems' JSON result for map id, or every map, without the files it wrote.
      #: (String?) -> Hash[String, untyped]
      def checked_report(id) = checked(id).last.first

      # The problems of map id, or every map, and list-member-problems' JSON result for them, with whether its
      # next_action names a command, naming each principle whose record a later copy wrote as waiting on an upgrade,
      # its members compared read-only. printing is the invocation its commands name.
      #: (String?, ?Views::Invocation) -> [Models::ProblemReport, [Hash[String, untyped], Views::ProblemNextAction]]
      def checked(id, printing = invocation)
        waiting = waiting(id)
        problems = Models::ProblemReport.for(@project, id)
        [problems, member_problems(problems, waiting, printing)]
      end

      # Each principle, map id's or every map's, whose record a later copy wrote, so its audits wait on an upgrade.
      #: (String?) -> Views::RecordsWaitingOnAnUpgrade
      def waiting(id) = older_copies.all_waiting_on_an_upgrade(id ? [id] : @principles.ids)

      # In git, what gives each principle's members with no baseline one, from problems and report, its result; none
      # outside git.
      #: (Models::ProblemReport, Hash[String, untyped], Views::Invocation) -> Array[String]
      def no_baseline_lines(problems, report, printing)
        return [] unless @history.inside_git?

        Views::ProblemResult.new(printing).no_baseline_actions(report, problems.files_to_commit(@principles))
                            .map(&:to_s)
      end

      # The result for problems, every member of map id or of every map that is broken or whose own text changed,
      # and each principle waiting on an upgrade.
      # naming_beside says whether each changed member's entry names the passages its edit changed beside; the
      # session-start lines count members alone, so a session starts with no read for them.
      #: (Models::ProblemReport, Views::RecordsWaitingOnAnUpgrade, Views::Invocation, ?naming_beside: bool)
      #|  -> [Hash[String, untyped], Views::ProblemNextAction]
      def member_problems(problems, waiting, printing, naming_beside: true)
        report = with_histories(problems, naming_beside:)
        facts = Views::ProblemFacts.new(not_read: @project.unread_older_files,
                                        no_baseline_files: problems.files_to_commit(@principles),
                                        audit_files: problems.audit_files_to_commit(@principles),
                                        acknowledgeable: offered(problems, waiting), waiting:)
        Views::ProblemResult.new(printing).checked_naming_commands(report, facts, too_short:)
      end

      # problems' report, each changed member with the history of the commits that changed it since its baseline,
      # naming the passages they edited beside while naming_beside.
      #: (Models::ProblemReport, naming_beside: bool) -> Hash[String, untyped]
      def with_histories(problems, naming_beside:)
        problems.checked do |map_id, member, baseline, now, mapping|
          history = @project.principle_history(map_id, mapping:).member_history(member, baseline:, now:)
          stopped = history.fetch("stopped_at")
          shown = history.merge("stopped_at" => stopped.except("sha"))
          naming_beside ? with_passages_beside(shown, map_id, member, since: stopped["sha"]) : shown
        end
      end

      # history, member of map_id's, with the passages its commits edited beside on their own lines named, since
      # the newest commit it found matching the member's baseline; as it was when the walk stopped for another
      # reason, or they edited none.
      #: (Hash[String, untyped], String, Models::Member, since: String?) -> Hash[String, untyped]
      def with_passages_beside(history, map_id, member, since:)
        return history unless since && history.dig("stopped_at", "reason") == "baseline_matched"

        names = Models::PassagesEditedBeside.new(@project, member, principle_id: map_id).named(since:)
        names.empty? ? history : history.merge("edited_beside" => names)
      end

      # While requests are logged here, each member of the project's own files too short to find in one, by its
      # principle, id and the move-member options that widen it; none otherwise, since only the scan needs them.
      #: () -> Array[Hash[String, String]]
      def too_short
        return [] unless @project.request_logging.in_use?

        Models::MembersInLoggedRequests.too_short_in(@project).map do |member|
          { "principle" => member.principle, "id" => member.id, "move" => member.move_placeholders }
        end
      end

      # The one-member audits problems offers, but for the principles waiting on an upgrade, whose audits wait.
      #: (Models::ProblemReport, Views::RecordsWaitingOnAnUpgrade) -> Views::AcknowledgementsOffered
      def offered(problems, waiting)
        offer = problems.acknowledgements(except: waiting.principles)
        Views::AcknowledgementsOffered.new(offer.together, last: offer.last, outside_history: offer.outside_history)
      end
    end
  end
end
