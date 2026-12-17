# typed: strict
# frozen_string_literal: true

require "shellwords"
require_relative "../error"
require_relative "../models/answer_text"
require_relative "../models/audit"
require_relative "../models/carried_assessments"
require_relative "../models/map_format_raise"
require_relative "../models/member"
require_relative "../models/member_grounds"
require_relative "../models/principle_history"
require_relative "../models/members_sharing_lines"
require_relative "../models/project"
require_relative "../models/record_format"
require_relative "../models/record_judged_against"
require_relative "../views/audit_result"
require_relative "../views/invocation"
require_relative "../views/lines_shared_with_member"
require_relative "../views/carrier_checks"
require_relative "../views/map_result"
require_relative "broken_member_repairs"
require_relative "older_copies"
require_relative "running_tool"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # What every command controller shares: the project and its models, the views that print, and the
    # running executable, which only a controller knows. Reads change nothing on disk, map writes touch only
    # the committed map, and audit writes only the committed audit record; lib/principles/CLAUDE.md owns the
    # naming rule that keeps the three apart.
    class Command
      # The command as the agent can run it from a checkout or an installed gem: this Ruby and this checkout's
      # executable, because this tool is not on the PATH there. The path is shell-quoted, since an install
      # directory may hold a space. An entry point that is on the PATH names itself instead.
      INVOCATION = "ruby #{Shellwords.escape(File.expand_path("../../../exe/principles", __dir__))}".freeze #: String

      # tool is this run of the tool: the executable every printed command names, and the version running.
      #: (Models::Project, tool: RunningTool) -> void
      def initialize(project, tool:)
        @project = project
        @tool = tool
        @principles = @project.principles #: Models::MappedPrinciples
        @audit_records = @project.audit_records #: Models::AuditRecords
        @history = @project.history #: Models::ProjectHistory
      end

      # Runs command; each controller runs its own group's commands and refuses the rest.
      #: (String, String?, Hash[String, untyped]) -> untyped
      def call(command, _id, _options)
        naming_the_executable { unknown(command) }
      end

      private

      # The command's shared history view for principle_id's map.
      #: (String) -> Models::PrincipleHistory
      def principle_history(principle_id)
        @project.principle_history(principle_id)
      end

      # Saves the map, and nothing else, then prints the result the block builds from the map as written, saying
      # when the write raised the map to a format some earlier release cannot read. A raise that would lock an older
      # copy out of a map it reads is refused first, unless the agent agreed to it with --raise-format.
      # options are the command's, given only by one that takes --raise-format, which agrees to the raise; unnamed is
      # map as it would be with its new member's name and reason left out, when it has one, whose format the refusal
      # weighs.
      #: (Models::Principle, ?Hash[String, untyped]?, ?Models::Principle?)
      #|   { (Views::PrintedPrinciple) -> Hash[String, untyped] } -> untyped
      def write_map(map, options = nil, unnamed = nil, &)
        raised = older_copies.map_format(Models::MapFormatRaise.new(@principles, map), options, unnamed)
        wrote = @principles.save(map)
        yield(printed_principle(map)).merge("wrote" => [wrote]).merge(raised.to_h)
      end

      # Runs the block, putting the running executable into any refusal a model raised, followed by this project,
      # so a repair runs on the same project from anywhere, as answer_with does. rerun, when given, prints the
      # command running now with another member id, which a refusal naming a near miss leads its repair with.
      #: [T] (?rerun: (^(String) -> String)?) { () -> T } -> T
      def naming_the_executable(rerun: nil, &)
        yield
      rescue Error => e
        refusal = printing_its_commands(rerun ? e.rerun_with_near_miss(&rerun) : e)
        raise broken_member_repairs.beside(older_copies.saying_how_to_update(refusal)).naming(invocation.prefix)
      end

      # refusal with each command its repair names printed for this project.
      #: (Error) -> Error
      def printing_its_commands(refusal)
        refusal.printing_commands do |command|
          invocation.listed_in_project(command.command, command.values, options: command.options, usage: command.usage)
        end
      end

      # The repairs this tool prints for members it cannot find, in this project's maps.
      #: () -> BrokenMemberRepairs
      def broken_member_repairs = BrokenMemberRepairs.new(@principles, invocation)

      #: (String) -> bot
      def unknown(command)
        raise Error.new("unknown_command", "Unknown command #{command}",
                        "To see every command: #{@tool.executable} --help")
      end

      # Where member is now and whether it changed since the record holding hashes assessed it.
      #: (Hash[String, untyped], Models::RecordedHashes) -> Hash[String, untyped]
      def fresh(member, hashes)
        found = Models::Member.new(member)
        @project.freshness(found.locator) { |sha| hashes.freshness(found.key, sha) }
      end

      # The controller this one hands part of its command to, over the same project and naming the same executable.
      #: [C < Command] (Class[C], **untyped) -> C
      def handed(controller, **)
        controller.new(@project, tool: @tool, **)
      end

      # The executable and project that printed commands name, and the folder a printed answer is saved in, built for
      # each run and never stored.
      #: () -> Views::Invocation
      def invocation
        answer_folder = @history.ignored_tmp_folder(Views::Invocation.answer_name("ID", "phase"))
        @tool.invocation(@project.root, answer_folder:)
      end

      # What the commands print about copies of principles older than the one that wrote the project's records.
      #: () -> OlderCopies
      def older_copies
        OlderCopies.new(@audit_records, project: @project, tool: @tool)
      end

      #: () -> Views::AuditResult
      def audit_result
        Views::AuditResult.new(invocation)
      end

      #: () -> Views::MapResult
      def map_result
        Views::MapResult.new(invocation, in_git: @history.inside_git?)
      end

      #: (String?) -> String
      def required_id(id)
        unless id
          raise Error.new("missing_id", "An id is required",
                          "To see each command's examples: #{@tool.executable} --help")
        end

        id
      end

      #: (untyped, String) -> String
      def text(value, field) = Models::AnswerText.new(value).required(field)

      # The principle as the view prints it, with each member's id beside its locator.
      #: (Models::Principle, ?members: Array[Hash[String, untyped]]) -> Views::PrintedPrinciple
      def printed_principle(map, members: map.members_shown)
        Views::PrintedPrinciple.new(id: map.id, file: @principles.file(map.id), description: map.description,
                                    members: members, activation: map.activation)
      end

      # Each member's hash at base, or nil outside git.
      #: (String?, Models::Principle) -> Hash[String, String]?
      def committed(base, map) = base ? @history.at(base).hashes(map.members.in_project) : nil

      # basis, its assessment id digesting the last commit that changed the map's file or a member's file at its base,
      # so a commit elsewhere leaves the id as it was.
      #: (Models::AssessmentBasis, Models::Principle) -> Models::AssessmentBasis
      def audited_basis(basis, map)
        base = basis.base or return basis
        basis.audited_at(@history.last_change(@principles.audited_files(map.id, map.members.in_project), at: base))
      end

      # When each of the map's members loads, by id, which a full audit's request lists against the activation and
      # show-principle prints, from the project's hooks as hooks read them.
      #: (Models::Principle, ?Models::HookCommands) -> Hash[String, Models::MemberLoads]
      def member_loads(map, hooks = @project.harness.hook_commands) = @project.harness.member_loads(map.members, hooks)

      # The check for each carrier kind the map's members are in, or only those ids names, in the order given, once
      # each, for a request where the agent judges or edits them.
      #: (Models::Principle, ?Array[String]?) -> Hash[String, untyped]
      def carrier_checks(map, ids = nil)
        kinds = member_loads(map).transform_values { it.carrier_kind.name }
        named = ids&.filter_map { |id| [id, kinds.fetch(id)] if kinds.key?(id) }&.to_h
        Views::CarrierChecks.new(named || kinds, invocation).to_h
      end

      # The members a full audit lists to check against its activation, each with the decision its last completed
      # audit, whose record is given or read now, accepted on the member's loading.
      #: (Models::Audit, ?Models::AuditRecord?) -> Models::LoadsToCheck
      def loads_to_check(audit, record = @audit_records.find(audit.id))
        audit.loads_to_check(member_loads(audit.map), record)
      end

      # The principle's audit record as it stands, as an assessment answer is judged against it: the members whose
      # loads it decides and the assessments it may carry forward, from one read of the record.
      #: (Models::Audit) -> Models::RecordJudgedAgainst
      def record_judged_against(audit)
        record = @audit_records.find(audit.id)
        Models::RecordJudgedAgainst.new(loads: loads_to_check(audit, record),
                                        carried: carried_assessments(audit, record), record: record)
      end

      # What each member's assessment was judged on beside its text: its map entry and when it loads.
      #: (Models::Audit) -> Models::MemberGrounds
      def grounds(audit) = audit.grounds(member_loads(audit.map))

      # Which members' last assessments a full audit carries forward, from its record, given or read now, and the
      # question it asks.
      #: (Models::Audit, ?Models::AuditRecord?) -> Models::CarriedAssessments
      def carried_assessments(audit, record = @audit_records.find(audit.id))
        audit.carried_assessments(record, grounds: grounds(audit), question: Views::AssessmentRequest.question)
      end

      # Where a member is in its file now, and the hash of what it says there.
      #: (Models::Locator) -> Models::LocatedText
      def snapshot(locator)
        @project.located_text(locator)
      end

      # The members sharing a line with member where it is now, in map and in the other maps, as add-member and
      # show-principle print them.
      #: (Models::Member, Models::Principle) -> Views::LinesSharedWithMember
      def lines_shared(member, map)
        Views::LinesSharedWithMember.new(**Models::MembersSharingLines.of(@project, member).facts_beside(map))
      end
    end
  end
end
