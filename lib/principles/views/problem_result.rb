# typed: strict
# frozen_string_literal: true

require_relative "../prose_list"
require_relative "invocation"
require_relative "members_with_no_baseline"
require_relative "maps_needing_members_or_audit"
require_relative "members_too_short_to_scan"
require_relative "principles_with_no_completed_audit"
require_relative "problem_facts"
require_relative "problem_next_action"
require_relative "records_waiting_on_an_upgrade"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # list-member-problems' result when no member is broken: each changed member, every state's count, and what
    # to do next, with commands for the invocation running now.
    class ProblemResult
      NOTHING_CHANGED = "Nothing to do: every member's own text is as its last audit or acknowledgement recorded it."

      OLDER_STATE = "An older version of this tool kept audit runs in this file. This version does not read " \
                    "it, so an audit recorded only there is not a baseline. Start a new audit to make one."

      # The lead before the acknowledgements, which leaves the agent to judge each change.
      ACKNOWLEDGE_LEAD = "Acknowledge members that still say the same thing with start-audit --member below; if " \
                         "one's meaning changed, or its check is new, changed or fails, run start-audit ID:"

      #: (Invocation) -> void
      def initialize(invocation)
        @invocation = invocation
        freeze
      end

      # report holds "members", the changed members, and "counts"; facts what the result says beside it.
      #: (Hash[String, untyped], ?ProblemFacts) -> Hash[String, untyped]
      def checked(report, facts = ProblemFacts.new)
        checked_naming_commands(report, facts).first
      end

      # The same result, and its next step as values, saying whether it names a command, before which --short names
      # the project once, and holding apart the line asking to commit files first, so no view reads the action's text
      # to find either. too_short are the members to widen, as MembersTooShortToScan takes them.
      #: (Hash[String, untyped], ?ProblemFacts, ?too_short: Array[Hash[String, String]])
      #|  -> [Hash[String, untyped], ProblemNextAction]
      def checked_naming_commands(report, facts = ProblemFacts.new, too_short: [])
        unless facts.not_read.empty?
          report = report.merge("not_read" => facts.not_read.map { { "file" => it, "because" => OLDER_STATE } })
        end
        report = report.merge("records_waiting_on_an_upgrade" => facts.waiting.to_a) unless facts.waiting.empty?
        widening = MembersTooShortToScan.new(@invocation, too_short)
        action = next_action(report, facts, widening.lines)
        [report.merge(widening.field, "next_action" => action.in_full(NOTHING_CHANGED)), action]
      end

      # report, with each member's history leaving out its commits unless history, which an agent asks for with
      # --history: the rest says what changed and what clears it.
      #: (Hash[String, untyped], history: bool) -> Hash[String, untyped]
      def listed(report, history:)
        return report if history || !report.key?("members")

        report.merge("members" => report.fetch("members").map do |member|
          member.key?("history") ? member.merge("history" => member.fetch("history").except("commits")) : member
        end)
      end

      # For each principle with members no baseline holds, what gives them one: outside git a completed audit,
      # and in git committing the files no_baseline_files names.
      #: (Hash[String, untyped], Hash[String, Array[String]]) -> Array[MembersWithNoBaseline]
      def no_baseline_actions(report, no_baseline_files)
        report.fetch("no_baseline_because", {}).map do |id, because|
          MembersWithNoBaseline.new(id: id, count: report.fetch("compared_with").fetch(id).fetch("no_baseline"),
                                    because: because, audit: @invocation.full_audit(id),
                                    files: no_baseline_files.fetch(id, []))
        end
      end

      private

      # What to do next for report, given facts and the lines widening members: the line asking to commit files
      # first, apart, then each other kind of action on lines of its own, empty when none applies, and
      # whether it names a command: every changed, unaudited, mapping and widening action does, a no-baseline one as
      # it says, and neither the mapping notice nor a waiting principle's update sentence does.
      #: (Hash[String, untyped], ProblemFacts, Array[String]) -> ProblemNextAction
      def next_action(report, facts, widening)
        mapping = MapsNeedingMembersOrAudit.new(@invocation, report: report, files_to_commit: facts.no_baseline_files,
                                                             waiting: facts.waits)
        commit = commit_first(report, facts)
        commanding = commanding_actions(report, facts)
        no_baseline = no_baseline_actions(report, facts.no_baseline_files)
        after = [*commanding, mapping.notice, *no_baseline.map(&:to_s), *mapping.actions, *widening,
                 *facts.waiting.lines]
        ProblemNextAction.new(commit_first: commit, after_commit: after,
                              names_a_command: names_a_command?(commit, commanding + widening, no_baseline, mapping),
                              acknowledges: facts.acknowledges?)
      end

      # The actions for report that name a command each, given facts: the audits of changed members, then the
      # audits of members no audit has assessed.
      #: (Hash[String, untyped], ProblemFacts) -> Array[String]
      def commanding_actions(report, facts)
        [changed_action(report, facts.acknowledgeable, facts.waits), unaudited_action(report, facts.waits)].compact
      end

      # The line asking to commit, before the audits of report's changed members, the files facts names an audit of
      # their principles refusing, but for principles waiting on an upgrade, whose audits wait.
      #: (Hash[String, untyped], ProblemFacts) -> String?
      def commit_first(report, facts)
        audited = report.fetch("members").map { it.fetch("principle") }
        files = facts.audit_files.slice(*audited).except(*facts.waits).values.flatten.uniq
        return if files.empty?

        "Commit #{ProseList.new(files)} first: an audit judges committed text, and start-audit refuses a file " \
          "that differs from the last commit."
      end

      # Whether any of the actions that may name a command does, counting the line asking to commit first, commit, as
      # one that does.
      #: (String?, Array[String], Array[MembersWithNoBaseline], MapsNeedingMembersOrAudit) -> bool
      def names_a_command?(commit, commanding, no_baseline, mapping)
        !commit.nil? || !commanding.empty? || no_baseline.any?(&:names_a_command?) || !mapping.actions.empty?
      end

      # For each principle with a changed member, its audits, each command ending its own line: where acknowledgeable
      # names members a one-member audit may judge, one acknowledgement for all of them, filled and shell-quoted so
      # the agent types no id, after one lead saying when to audit in full instead; the full audit for a principle
      # with a changed member no acknowledgement may judge, with no condition, as nothing else applies to it. None for
      # a principle in waits, whose audits wait on an upgrade, nor one awaiting its first full audit, whose audit
      # unaudited_action names already.
      #: (Hash[String, untyped], AcknowledgementsOffered, Array[String]) -> String?
      def changed_action(report, acknowledgeable, waits)
        changed = report.fetch("members").group_by { it.fetch("principle") }
                        .except(*waits, *report.fetch("awaiting_first_audit", []))
        full = changed.filter_map { |id, members| full_audit_line(id, members, acknowledgeable) }
        acknowledging = acknowledgeable.lines(@invocation)
        lines = [*(ACKNOWLEDGE_LEAD unless acknowledging.empty?), *acknowledging, *full]
        lines.empty? ? nil : lines.join("\n")
      end

      # The full audit of principle id, for its changed members no acknowledgement offered may judge, saying why when
      # it is that this history lacks the commit they were last judged at, or nil when the acknowledgement takes in
      # every one.
      #: (String, Array[Hash[String, untyped]], AcknowledgementsOffered) -> String?
      def full_audit_line(id, members, offered)
        acknowledged = offered.members_of(id)
        return if members.all? { acknowledged.include?(it.fetch("id")) }

        other = acknowledged.empty? ? "" : " other"
        "Audit #{id} in full to judge its#{other} changed members#{offered.why_in_full(id)}: " \
          "#{@invocation.full_audit(id)}"
      end

      # Members compared only with the commit that mapped them have never been assessed, so neither "changed" nor
      # "unchanged" says whether they carry their principle: those added to an audited principle by principle, and
      # every principle awaiting its first full audit in one line, but those in waits.
      #: (Hash[String, untyped], Array[String]) -> String?
      def unaudited_action(report, waits)
        awaiting = report.fetch("awaiting_first_audit", [])
        lines = [added_members_action(report, awaiting + waits)]
        unless awaiting.empty?
          audits = awaiting.map { |id| @invocation.full_audit(id) }
          lines << PrinciplesWithNoCompletedAudit.new(ids: awaiting, audits:).to_s
        end
        lines.compact.empty? ? nil : lines.compact.join("\n")
      end

      # Each principle's members no audit has assessed, on its own line with its audit, but for the principles
      # left_out names: those awaiting their first full audit, and those whose audits wait on an upgrade.
      #: (Hash[String, untyped], Array[String]) -> String?
      def added_members_action(report, left_out)
        unseen = report.fetch("compared_with", {}).except(*left_out).filter_map do |id, counts|
          count = counts.fetch("mapping_commit", 0)
          next unless count.positive?

          "#{count} member#{"s" unless count == 1} of #{id}: #{@invocation.full_audit(id)}"
        end
        return nil if unseen.empty?

        ["No audit has assessed these yet, so whether they carry their principle is unknown, changed or not:",
         *unseen].join("\n")
      end
    end
  end
end
