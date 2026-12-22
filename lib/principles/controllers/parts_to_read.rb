# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../models/evidence_lines_since"
require_relative "../models/turn_position"
require_relative "../models/loading_decision"
require_relative "../models/other_principles"
require_relative "../models/principle_sources"
require_relative "../models/prior_decision_fields"
require_relative "../models/recent_decision_commits"
require_relative "../models/uncommitted_outside_the_map"
require_relative "../views/always_loaded_bytes_result"
require_relative "../views/loads_to_check_result"
require_relative "../views/open_findings_elsewhere_result"
require_relative "../views/other_principles_unjudged_result"
require_relative "../views/outside_the_map_result"
require_relative "../views/package_since_last_audit_result"
require_relative "../views/ported_packages_result"
require_relative "../views/prior_findings_result"
require_relative "../views/fixed_at_last_and_earlier_audits_result"
require_relative "../views/commits_under_the_principle"
require_relative "logged_requests_part"
require_relative "members_to_assess"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # The parts a full audit's request lists beside its members, which FullAuditRequest hands over: each a list the
    # agent reads, with its instruction and its slots in the answer.
    class PartsToRead < Command
      # Each part listed only when it holds something, which start-audit --part answers as empty when it is left out.
      OPTIONAL = [Views::OutsideTheMapResult::PART, Views::PriorFindingsResult::PART,
                  Views::FixedAtLastAndEarlierAuditsResult::PART,
                  Views::FixedAtLastAndEarlierAuditsResult::EARLIER_PART,
                  Views::OpenFindingsElsewhereResult::PART, Views::LoadsToCheckResult::PART,
                  Views::PackageSinceLastAuditResult::PART, Views::AlwaysLoadedBytesResult::PART,
                  Views::OtherPrinciplesUnjudgedResult::PART, Views::PortedPackagesResult::PART,
                  Views::CommitsUnderThePrinciple::PART].freeze #: Array[String]

      # audit is the audit asked of the principle's map, listing the members its request lists and audited_files the
      # files its base commit is judged over.
      #: (Models::Project, tool: RunningTool, audit: Models::Audit, listing: MembersToAssess::Listing,
      #|  audited_files: Array[String]) -> void
      def initialize(project, tool:, audit:, listing:, audited_files:)
        super(project, tool: tool)
        @id = audit.map.id #: String
        @audit = audit
        @listing = listing
        @audited_files = audited_files
      end

      # What the agent reads beside the members, in order: the files outside the map that differ from the base commit,
      # which a check and the answer's evidence read as they are now; the prior findings; the findings other principles
      # leave open on members sharing these lines; what each port of the principle left out; and the members to check
      # against the activation; each when it lists any; on the meta-principle's audit, the release since its last audit,
      # the other principles with members no audit has judged and the bytes every session loads; and what the logged
      # requests show of the members, unless scanned is false, for a read that prints none of it; in git, first, the
      # commits that changed the map or a member's file since the last full audit, to find a recent decision in.
      # window is the logged requests the agent chose that part reads, or that it chose none yet.
      #: (Models::PriorFindings, Hash[String, untyped]?, scanned: bool, window: Models::LoggedRequestsWindow)
      #|   -> Array[Views::RequestPart]
      def listed(prior, loads, scanned:, window:)
        map = @audit.map
        [recent_decision_commits(prior), outside_the_map, prior_findings_part(prior), fixed_at_last_and_earlier_audits,
         Views::OpenFindingsElsewhereResult.new(@listing.open_findings_elsewhere).part,
         ported_packages(map), loads_part(loads), package_since_last_audit(map),
         other_principles_unjudged(map), always_loaded_bytes(map, prior), logged_requests_part(scanned, window)].compact
      end

      private

      # The part saying how far the listed members' text reached the logged requests, or why nothing shows it; unless
      # scanned, the scan itself does not run.
      #: (bool, Models::LoggedRequestsWindow) -> Views::RequestPart?
      def logged_requests_part(scanned, window)
        handed(LoggedRequestsPart, audit: @audit, listing: @listing).part(scanned:, window:)
      end

      #: (Models::Principle) -> Views::RequestPart?
      def ported_packages(map) = Views::PortedPackagesResult.new(Models::PrincipleSources.new(map).left_out).part

      # The part listing the members to check against the activation, each decision's template printing the
      # placeholders an answer leaves as printed to give none; nil when none is listed.
      #: (Hash[String, untyped]?) -> Views::RequestPart?
      def loads_part(loads)
        Views::LoadsToCheckResult.new(invocation, loads, @id, placeholders: Models::LoadingDecision::PLACEHOLDERS.to_h)
                                 .part
      end

      # The part listing each other principle with members no audit has judged as they are now, as
      # list-member-problems reports them, for the principle whose audit states them; nil for any other.
      #: (Models::Principle) -> Views::RequestPart?
      def other_principles_unjudged(map)
        return unless map.keeps_others_held?

        listed = Models::OtherPrinciples.of(@project, but: map.id).unjudged.map do |other, members|
          Views::PrincipleWithChangedMembers.new(principle_id: other, members: members)
        end
        Views::OtherPrinciplesUnjudgedResult.new(listed).part
      end

      # The part stating the release of principles the last completed audit ran under beside the one now, and
      # whether the passage changed since, for a principle whose audit keeps one; nil for any other.
      #: (Models::Principle) -> Views::RequestPart?
      def package_since_last_audit(map)
        now = @tool.release_kept_by(map) or return
        last = @audit_records.find(map.id)&.last_completed&.package
        Views::PackageSinceLastAuditResult.new(invocation, at_last_audit: last&.version, now: now.version,
                                                           passage_changed: last && now.passage_changed_since?(last),
                                                           mapped: package_parts_mapped(map))
                                          .part(wired_without_recurring_costs:
                                                  @project.harness.wired_without_recurring_costs?(@tool.runs_from))
      end

      # The part stating the bytes the project loads into every session, beside the total at the commit the last
      # completed audit was based on, and the description bytes of the skills it ships in its plugin, for a principle
      # whose audit keeps the others held; nil for any other.
      #: (Models::Principle, Models::PriorFindings) -> Views::RequestPart?
      def always_loaded_bytes(map, prior)
        return unless map.keeps_others_held?

        harness = @project.harness
        base = prior.last_audited_commit
        Views::AlwaysLoadedBytesResult.new(harness.always_loaded_files.always_loaded,
                                           at_last_audit: loaded_at_last_audit(base),
                                           shipped: harness.shipped_skill_descriptions.listed,
                                           shipped_at_last_audit: shipped_at_last_audit(base)).part
      end

      # The description bytes the skills the project shipped in its plugin at base listed; nil when there is no base
      # to read, as loaded_at_last_audit says why.
      #: (String?) -> Integer?
      def shipped_at_last_audit(base)
        @history.at(base).shipped_skill_descriptions&.total if base && @history.inside_git?
      end

      # The total the project loaded into every session at base, with base; or why there is none, as
      # AlwaysLoadedBytesResult names it.
      #: (String?) -> (Hash[String, untyped] | String)
      def loaded_at_last_audit(base)
        return Views::AlwaysLoadedBytesResult::OUTSIDE_GIT unless @history.inside_git?
        return Views::AlwaysLoadedBytesResult::FIRST_AUDIT unless base

        loaded = @history.at(base).always_loaded_files or return Views::AlwaysLoadedBytesResult::COMMIT_NOT_FOUND
        { "commit" => base, "total" => loaded.always_loaded.fetch("total") }
      end

      # Each part of principles an upgrade can change that map's members are, from the hooks every host reads and,
      # where a member's part asks, its text now.
      #: (Models::Principle) -> Array[String]
      def package_parts_mapped(map)
        hooks = @project.harness.hook_commands(Models::HookCommands::ON_EVERY_HOST)
        map.members.package_parts(hooks) { |member| @project.member_text(member.locator) }
      end

      # The part listing the prior findings, in git with each evidence item saying whether it is found now and, where
      # this history holds the commit the audit that left them open was based on, whether its text changed since;
      # nil when there are none.
      #: (Models::PriorFindings) -> Views::RequestPart?
      def prior_findings_part(prior)
        base = prior.last_audited_commit
        held = base.nil? || @history.holds?(base)
        shown = prior.shown do |item, since|
          facts = Models::EvidenceLinesSince.of(item, since:, project: @project).facts
          held ? facts : facts.except("changed_since_last_audit")
        end
        Views::PriorFindingsResult.new(shown, placeholders: Models::PriorDecisionFields::TEMPLATE_PLACEHOLDERS,
                                              last_audited_commit: base, base_held: held).part
      end

      # The part listing what the last completed audit fixed or resolved, and what earlier ones did as the record's
      # history in git holds it, each with why; nil when none did either.
      #: () -> Views::RequestPart?
      def fixed_at_last_and_earlier_audits
        last = @audit_records.find(@id)&.last_completed
        earlier = @audit_records.earlier_fixes(@id, last_audited_at: last&.fixes&.audited_at)
        fixes = last ? last.fixes.to_a : []
        Views::FixedAtLastAndEarlierAuditsResult.new(fixes, earlier: earlier.listed,
                                                            earlier_left_out: earlier.left_out).part
      end

      # The part listing the commits a recent decision may be in; nil when no commit changed the map or a member's file
      # since the last full audit, outside git too.
      #: (Models::PriorFindings) -> Views::RequestPart?
      def recent_decision_commits(prior)
        commits = Models::RecentDecisionCommits.of(@history, @audited_files, since: prior.last_audited_commit)
        return unless commits.any?

        Views::CommitsUnderThePrinciple.new(last_audited_commit: prior.last_audited_commit, paths: @audited_files,
                                            commits: commits.listed, more: commits.more?).part
      end

      # The part naming the files outside the map that differ from the base commit, or nil when none do.
      #: () -> Views::RequestPart?
      def outside_the_map
        outside = @history.uncommitted_outside(@audited_files)
        Views::OutsideTheMapResult.new(outside && Models::UncommittedOutsideTheMap.new(outside).shown).part
      end
    end
  end
end
