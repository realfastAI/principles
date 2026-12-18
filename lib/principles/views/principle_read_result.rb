# typed: strict
# frozen_string_literal: true

require_relative "findings_result"
require_relative "invocation"
require_relative "printed_principle"
require_relative "member_repairs"
require_relative "prompts"
require_relative "listed_principles"
require_relative "records_waiting_on_an_upgrade"
require_relative "visible_text"
require_relative "../prose_list"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # The JSON results of reading principles, show-principle and list-principles, with commands for the invocation
    # running now. They change with what a read reports, such as freshness and repairs; MapResult prints the writes.
    class PrincipleReadResult
      # The fields of a kept assessment show-principle --member prints: the judgement and its sighting, not what it
      # was judged on.
      ASSESSMENT_SHOWN = %w[assessed_at assessment delivery observation observed_at].freeze

      # The raise naming a member makes, as list-principles' naming nudge states it: the format the map is, the one
      # naming writes and the first release that reads it.
      class NamingRaise
        #: Integer
        attr_reader :from, :to
        #: String
        attr_reader :release

        #: (from: Integer, to: Integer, release: String) -> void
        def initialize(from:, to:, release:)
          @from = from
          @to = to
          @release = release
          freeze
        end
      end

      #: (Invocation) -> void
      def initialize(invocation)
        @invocation = invocation
        freeze
      end

      # show-principle: each member with where its text is now and its freshness, and each member repairs names, those
      # an audit would refuse, with its repair_with commands, from the moves repairs gives it.
      # hook_settings_not_read names each project settings file whose hooks this tool could not read.
      # loaded_files lists each file the members load once, with the total of those loading at session start.
      # unresolved names each plugin member no installed plugin gives, which no repair is offered for.
      #: (PrintedPrinciple, repairs: Hash[String, Array[MemberRepairs::Move]],
      #|  ?hook_settings_not_read: Array[Hash[String, String]], ?loaded_files: Hash[String, untyped],
      #|  ?unresolved: Array[String]) -> Hash[String, untyped]
      def shown(principle, repairs:, hook_settings_not_read: [], loaded_files: {}, unresolved: [])
        unread = hook_settings_not_read.empty? ? {} : { "hook_settings_not_read" => hook_settings_not_read }
        { "id" => principle.id, "map_file" => principle.file, **principle.declared,
          "members" => principle.members.map { |member| repaired(principle.id, member, repairs) },
          **loaded_files, **unread, "next_action" => shown_next_action(principle, repairs.keys, unresolved) }
      end

      # show-principle --member: one member of principle_id, where it is now and how fresh, beside the assessment the
      # last completed audit kept for it and the last acknowledgement since, without what either was judged on, and
      # nothing of the other members.
      #: (String, Hash[String, untyped], Hash[String, untyped]?, Hash[String, untyped]?) -> Hash[String, untyped]
      def one_member(principle_id, member, assessment, acknowledgement)
        judged = { "last_assessment" => assessment&.slice(*ASSESSMENT_SHOWN),
                   "last_acknowledgement" => acknowledgement&.slice("acknowledged_at", "reason", "commit") }
        { "id" => principle_id, "member" => member.merge(judged.compact),
          "next_action" => "To see every member of #{principle_id}: " \
                           "#{@invocation.in_project("show-principle", principle_id)}" }
      end

      # shown, show-principle's result for principle_id printed without when each member's file loads, its next_action
      # naming --loads, which prints that too.
      #: (Hash[String, untyped], String) -> Hash[String, untyped]
      def without_loads(shown, principle_id)
        asked = @invocation.in_project("show-principle", principle_id, usage: "--loads")
        lines = @invocation.in_project("show-principle", principle_id, usage: "--lines")
        shown.merge("next_action" => "#{shown.fetch("next_action")}\nTo see when each member's file loads, and its " \
                                     "size: #{asked}\nTo list each member on a line: #{lines}")
      end

      # list-principles: entries, what waits on an upgrade and how to update, as ListedPrinciples prints them.
      #: (Array[Hash[String, untyped]], ?waiting: RecordsWaitingOnAnUpgrade, ?update: String?) -> Hash[String, untyped]
      def listing(entries, waiting: RecordsWaitingOnAnUpgrade::NONE, update: nil)
        ListedPrinciples.new(@invocation, entries, waiting:, update:).to_h
      end

      # list-principles --lines: each mapped principle's id on a line of its own, for a shell loop; nothing when none
      # is mapped.
      #: (Array[String]) -> Lines
      def ids(ids) = Lines.new(stdout: ids.map { "#{it}\n" }.join, stderr: "", status: 0)

      # show-principle --lines: each member on a line of tab-separated fields, its id, the lines it spans, or its
      # freshness where it spans none, and what it carries in brief, each written through VisibleText so a member
      # stays on its own line. members holds each one's id, in_brief, freshness and any first_line and last_line.
      #: (Array[Hash[String, untyped]]) -> Lines
      def member_lines(members)
        text = members.map do |member|
          where = member["first_line"] ? "#{member["first_line"]}-#{member["last_line"]}" : member.fetch("freshness")
          "#{[member.fetch("id"), where, member.fetch("in_brief")].map { VisibleText.new(it).to_s }.join("\t")}\n"
        end
        Lines.new(stdout: text.join, stderr: "", status: 0)
      end

      # Each of list-principles' entries with its principle's open findings, a line each, for --open-findings. open
      # maps each principle id to its findings' plain fields, as list-open-findings --lines takes them.
      #: (Array[Hash[String, untyped]], Hash[String, Array[Hash[String, untyped]]]) -> Array[Hash[String, untyped]]
      def with_open_findings(entries, open)
        findings = FindingsResult.new(@invocation)
        entries.map do |entry|
          entry.merge("open_findings" => open.fetch(entry.fetch("id"), []).map { findings.summary(it) })
        end
      end

      # list-principles' change-member-name for member_id, the first of principle_id's members without a name, left
      # for the agent to give the name; nothing when every member has one. Where naming raises the map past what an
      # older copy reads, as naming says, it states that raise first and agrees to it, since without --raise-format
      # the command would be refused.
      #: (String, String?, ?naming: NamingRaise?) -> Hash[String, String]
      def name_the_first(principle_id, member_id, naming: nil)
        return {} unless member_id

        usage = naming ? "--name NAME --raise-format" : "--name NAME"
        named = @invocation.in_project("change-member-name", principle_id, member_id, usage:)
        return { "name_the_first" => named } unless naming

        { "name_the_first" => "Naming a member raises #{principle_id}'s map from format #{naming.from} to " \
                              "#{naming.to}, which principles before #{naming.release} cannot read. Once every " \
                              "copy reading it is #{naming.release} or later, this names the first: #{named}" }
      end

      # list-principles' note on the meta-principle's map, kept in file, when it has no members, with the two ways on.
      #: (String) -> Hash[String, String]
      def no_members(file)
        setup = @invocation.in_project("show-meta-principle-passage")
        { "no_members" => "This map has no members, as a setup that wrote it before its first member, or removing " \
                          "its last member, leaves it. Either remove #{file} and commit the removal, or add its " \
                          "first member with the add-member this prints: #{setup}" }
      end

      private

      # member, with its repairs when repairs names it.
      #: (String, Hash[String, untyped], Hash[String, Array[MemberRepairs::Move]]) -> Hash[String, untyped]
      def repaired(id, member, repairs)
        MemberRepairs.new(@invocation).beside(id, member, repairs[member.fetch("id")])
      end

      # Repair each member in broken, the ids of those an audit would refuse, and say which plugin members in
      # unresolved no installed plugin gives; otherwise audit when one changed or was never assessed.
      #: (PrintedPrinciple, Array[String], Array[String]) -> String
      def shown_next_action(principle, broken, unresolved)
        unless broken.empty? && unresolved.empty?
          return [repair_broken(broken), unresolved_plugin_members(unresolved)].compact.join(" ")
        end

        "Audit when a member is changed or unassessed: #{@invocation.full_audit(principle.id)}"
      end

      #: (Array[String]) -> String?
      def repair_broken(broken)
        return if broken.empty?

        "Repair each member that cannot be found or read before auditing, with one of the commands in its " \
          "repair_with: #{broken.join(", ")}."
      end

      #: (Array[String]) -> String?
      def unresolved_plugin_members(unresolved)
        return if unresolved.empty?

        "No plugin installed for this project gives #{ProseList.new(unresolved)}; each one's error says why and " \
          "how to resolve it."
      end
    end
  end
end
