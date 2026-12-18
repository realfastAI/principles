# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../models/carried_member"
require_relative "../models/carried_unless_judged"
require_relative "../models/check_since_last_audit"
require_relative "../models/member_assessments"
require_relative "../models/reported_check"
require_relative "../models/open_findings_elsewhere"
require_relative "../models/member_text_read"
require_relative "../views/acknowledged_since_last_audit"
require_relative "../views/assessed_members"
require_relative "../views/read_the_change"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # The members a full audit's request lists, which Audit hands over for start-audit: each as the agent assesses
    # it, beside what the principle's audit record says of it since the last full audit.
    class MembersToAssess < Command
      # The members a full audit's request lists, each as the agent assesses it, and the findings other principles
      # leave open on members sharing their lines, each once, which each member's mapped_elsewhere names by id.
      class Listing
        #: Array[Hash[String, untyped]]
        attr_reader :members

        #: Array[Hash[String, untyped]]
        attr_reader :open_findings_elsewhere

        #: (members: Array[Hash[String, untyped]], open_findings_elsewhere: Array[Hash[String, untyped]]) -> void
        def initialize(members:, open_findings_elsewhere:)
          @members = members
          @open_findings_elsewhere = open_findings_elsewhere
          freeze
        end

        # The members as the request lists them, beside carrier_checks, the check for each carrier kind they are in,
        # each template printing the placeholders an answer leaves as printed to give none.
        #: (Hash[String, untyped]) -> Views::AssessedMembers
        def assessed(carrier_checks)
          Views::AssessedMembers.new(@members, reviewed_check_placeholders: Models::ReportedCheck::PLACEHOLDERS.to_h,
                                               unchanged_check_placeholders:
                                                 Models::ReportedCheck::UNCHANGED_PLACEHOLDERS.to_h,
                                               assessment_placeholders: {
                                                 Views::AssessedMembers::FRESH =>
                                                   Models::MemberAssessments::NAMED_PLACEHOLDER,
                                                 Views::AssessedMembers::CARRIED_UNLESS_JUDGED =>
                                                   Models::CarriedUnlessJudged::ASSESSMENT.slotted
                                               },
                                               carrier_checks:)
        end
      end

      # principle_id names the principle whose members are listed, against its audit record now.
      #: (Models::Project, tool: RunningTool, principle_id: String) -> void
      def initialize(project, tool:, principle_id:)
        super(project, tool: tool)
        @principle_id = principle_id
        @record = @audit_records.find(principle_id) #: Models::AuditRecord?
        @completed = @record&.last_completed #: Models::AuditRecord?
        @checks = Models::CheckSinceLastAudit.new(principle_history: principle_history(principle_id),
                                                  record: @record) #: Models::CheckSinceLastAudit
      end

      # Each member of audit's map as the assessment request shows it, located as current has it: id, role, lines,
      # the evidence that locates it and the check that enforces it, if any, with whether the last audit already had
      # it run, the edits to it acknowledged since that audit, its last assessment carried forward by audit, or why
      # it is judged again with the command that shows its file's edits since that audit, and the other
      # principles' members sharing its lines, beside the findings their principles leave open on them.
      #: (Models::Audit, Models::MemberSnapshots) -> Listing
      def listed(audit, current)
        map = audit.map
        carried = carried_assessments(audit)
        elsewhere = elsewhere(map, current)
        kinds = member_loads(map).transform_values { it.carrier_kind.name }
        members = map.members_shown.map do |fields|
          justified(fields, kinds).merge(member_listed(fields, carried, elsewhere, current))
        end
        Listing.new(members: members, open_findings_elsewhere: elsewhere_listed(elsewhere, current))
      end

      private

      # One member of the map, from its fields there, as the request lists it: located as current has it, with its
      # check, the edits acknowledged since the last full audit, its carried assessment or why it is judged again,
      # and the other principles' members sharing its lines.
      #: (Hash[String, untyped], Models::CarriedAssessments, Models::OpenFindingsElsewhere, Models::MemberSnapshots)
      #|  -> Hash[String, untyped]
      def member_listed(fields, carried, elsewhere, current)
        member = Models::Member.new(fields)
        judged = carried(member, carried, elsewhere)
        changed = changed_since(fields, judged, current)
        located(member, current).merge(checked(member), acknowledged(fields, changed["read_the_change"]), judged,
                                       changed, shared_lines(member, elsewhere))
      end

      # What a member's entry says justifies it, led by its name, which output shows first, and its reason, null
      # when it has none, for the audit to ask for, beside the kind of carrier its file is, the fact it is judged on.
      #: (Hash[String, untyped], Hash[String, String]) -> Hash[String, untyped]
      def justified(fields, kinds)
        { **fields.slice("name"), "reason" => fields["reason"], "carrier" => kinds.fetch(fields.fetch("id")) }
      end

      # Each finding elsewhere names, once, with each evidence item's lines beside this audit's members, where current
      # locates them; the project locates each item now.
      #: (Models::OpenFindingsElsewhere, Models::MemberSnapshots) -> Array[Hash[String, untyped]]
      def elsewhere_listed(elsewhere, current)
        elsewhere.listed(current.audited_lines) { |locator| @project.located_text(locator) }
      end

      # The other principles' members sharing a line with each member of map where current locates it, with the
      # findings their records leave open on them, each record read once. The request id hashes this
      # principle's members, not other maps or their records: another principle changing after the request is its
      # own audit to judge, and does not make this one stale.
      #: (Models::Principle, Models::MemberSnapshots) -> Models::OpenFindingsElsewhere
      def elsewhere(map, current)
        sharing = map.members.ids.to_h do |id|
          [id, Models::MembersSharingLines.new(@project, current.of(id), id: id).elsewhere(except: @principle_id)]
        end
        Models::OpenFindingsElsewhere.of(sharing, @audit_records)
      end

      # The other principles' members sharing a line with member, each with its role there, so a contradiction
      # between the two maps shows in this audit, naming the findings that principle leaves open on it, so one
      # problem is not raised under both; nothing when there are none.
      #: (Models::Member, Models::OpenFindingsElsewhere) -> Hash[String, untyped]
      def shared_lines(member, elsewhere)
        Views::LinesSharedWithMember.new(mapped_elsewhere: elsewhere.beside(member.id)).to_h
      end

      # The member's last assessment carried forward, with whether any evidence it cited changed since and, in git,
      # whether its file changed since the last full audit's base commit, outside the member, whose own text did not;
      # or why it is judged again. These are facts: the agent may re-judge any carried member. fact_fires names
      # those that fire, another principle's finding open on its lines among them, so the request prints the member
      # whole rather than compactly.
      #: (Models::Member, Models::CarriedAssessments, Models::OpenFindingsElsewhere) -> Hash[String, untyped]
      def carried(member, carried, elsewhere)
        shown = carried.shown(member.id) { |locator, sha| evidence_changed?(locator, sha) }
        kept = shown["carried_forward"] or return shown

        Models::CarriedMember.new(kept, file_change: file_change_outside(member),
                                        open_elsewhere: elsewhere.open_beside?(member.id),
                                        open_here: @record&.open_ids_on(member.key) || []).shown
      end

      # Whether member's file changed since the last full audit's base commit: nothing said with no such commit, as
      # outside git, or for a plugin member, whose file git holds no history of; unknown where this history lacks it.
      #: (Models::Member) -> Models::FileChangeOutsideMember
      def file_change_outside(member)
        base = @completed&.base_commit
        return Models::FileChangeOutsideMember::NOT_SAID if base.nil? || member.plugin_reference
        return Models::FileChangeOutsideMember::UNKNOWN unless @history.holds?(base)

        Models::FileChangeOutsideMember.new(@history.commits_since(base, member.path).any?)
      end

      # Whether the evidence at locator no longer hashes to sha, or can no longer be found.
      #: (Models::Locator, String) -> bool
      def evidence_changed?(locator, sha)
        snapshot(locator).sha256 != sha
      rescue Error
        true
      end

      # The member as the request names and locates it: id, role, evidence and its lines now, and for a plugin
      # member, where it comes from, read-only, at the version installed now.
      #: (Models::Member, Models::MemberSnapshots) -> Hash[String, untyped]
      def located(member, current)
        source = @project.installed_plugins.source_of(member)
        { "id" => member.id, "role" => member.role, "evidence" => [member.reference] }
          .merge(current.of(member.id).lines, source ? { "source" => source } : {})
      end

      # The command that shows the edits to a member judged again since the last full audit's base commit: to its
      # own lines, where current locates them, for part of a file at the same path then and now; else to its file,
      # over its path then and now. Nothing for a member carried forward, or with no such commit, as outside git or
      # before any full audit, or for a plugin member, whose file git holds no history of.
      #: (Hash[String, untyped], Hash[String, untyped], Models::MemberSnapshots) -> Hash[String, untyped]
      def changed_since(fields, judged, current)
        base = @completed&.base_commit
        member = Models::Member.new(fields)
        return {} unless judged["judge_because"] && base && !member.plugin_reference

        paths = principle_history(@principle_id).paths_from(base, member.key, fields)
        lines = member.traced_lines(paths, current.of(member.id).lines)
        { "read_the_change" => Views::ReadTheChange.new(since: base, paths:, lines:, held: @history.holds?(base)).to_s,
          **changed_lines(member, judged, base) }
      end

      # The changed lines of a whole-file member judged for its text changing since base, with no context, as
      # MemberTextRead says, beside the text it reads apart; nothing for another member, or one whose lines at
      # base cannot be found.
      #: (Models::Member, Hash[String, untyped], String) -> Hash[String, untyped]
      def changed_lines(member, judged, base)
        return {} unless Models::MemberTextRead.new(whole_file: member.whole_file?, listed: judged).changed_lines?

        lines = @project.member_lines(member.locator, since: base) or return {}
        { "changed_lines" => lines.regions(context: 0) }
      end

      # The edits to member acknowledged since the last full audit, which this audit judges together, with
      # its lines then and now, the old changed lines printed whatever their length, naming read_the_change, the
      # member's, which shows the whole change, for any still left out.
      #: (Hash[String, untyped], String?) -> Hash[String, untyped]
      def acknowledged(fields, read_the_change)
        last = @completed or return {}

        member = Models::Member.new(fields)
        made = last.members.acknowledgements_for(member.key)
        return {} if made.empty?

        base = last.base_commit.to_s
        lines = @project.member_lines_since_last_audit(member.locator, since: base)
                        .shown(read_instead: read_the_change, leave_sides_out: false)
        since = Views::AcknowledgedSinceLastAudit.new(last_audited_commit: base, member_lines: lines,
                                                      acknowledgements: made)
        { "acknowledged_since_last_audit" => since.to_h }
      end

      #: (Models::Member) -> Hash[String, untyped]
      def checked(member)
        hidden = member.check_hidden_characters
        @checks.entry(member).merge(hidden.empty? ? {} : { "check_hidden_characters" => hidden })
      end
    end
  end
end
