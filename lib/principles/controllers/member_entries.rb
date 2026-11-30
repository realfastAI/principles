# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "member_addition"
require_relative "member_entry_changes"
require_relative "plugin_member_addition"
require_relative "../models/authored_locator"
require_relative "../models/member_justification"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # The writes to one member's entry in the committed member map: where the member is, the part it plays
    # and the check that enforces it. This tool asks, the agent answers, and this tool writes the map and
    # nothing else.
    class MemberEntries < Command
      # Each command and the method that runs it.
      COMMANDS = {
        "add-member" => :add_member, "move-member" => :move_member,
        "remove-member" => :remove_member
      }.freeze #: Hash[String, Symbol]

      # Each location option and the name the agent typed it as.
      LOCATION_OPTIONS = { "section" => "--section", "starting_at" => "--starting-at",
                           "ending_at" => "--ending-at", "query" => "--query" }.freeze #: Hash[String, String]

      # The options beside --role that justify a new member, stored when given, in the order the map holds them.
      JUSTIFYING_OPTIONS = %w[name reason].freeze #: Array[String]

      #: (String, String?, Hash[String, untyped]) -> untyped
      def call(command, id, options)
        naming_the_executable(rerun: ->(member) { rerun(command, id.to_s, member, options) }) do
          run(command, id, options)
        end
      end

      private

      # Runs command on principle id: a change to what a member's entry says of it in MemberEntryChanges, any other
      # here.
      #: (String, String?, Hash[String, untyped]) -> untyped
      def run(command, id, options)
        changes = MemberEntryChanges::COMMANDS.key?(command)
        return handed(MemberEntryChanges).call(command, required_id(id), options) if changes

        method = COMMANDS[command] or unknown(command)
        send(method, required_id(id), options)
      end

      # command as the agent ran it on principle id, with member in place of the member id it gave, and its options
      # as given, each quoted for a shell and named as the agent typed it: a location by LOCATION_OPTIONS, any other,
      # such as --path or --role, by its own one-word name.
      #: (String, String, String, Hash[String, untyped]) -> String
      def rerun(command, id, member, options)
        flags = options.except("project", "member").flat_map do |name, value|
          [LOCATION_OPTIONS.fetch(name) { "--#{name}" }, value.to_s]
        end
        invocation.in_project(command, id, member, options: flags)
      end

      #: (String, Hash[String, untyped]) -> untyped
      def add_member(id, options)
        return handed(PluginMemberAddition).add(id, options, justified(options)) if options.key?("plugin")

        add_project_member(id, options)
      end

      # Adds a member from a project file, the map's own or a new one for the keeping principle.
      #: (String, Hash[String, untyped]) -> untyped
      def add_project_member(id, options)
        started = !@principles.mapped?(id)
        map = @principles.addable(id)
        member = new_member(options)
        addition = handed(MemberAddition, map: map, member: member)
        updated = map.adding(member)
        write_map(updated) do |printed|
          added = addition.printed(printed, added_to: updated)
          started ? added.merge(map_result.map_created(printed)) : added
        end
      end

      # The new member the options name: its place in its file, its opening stored as AuthoredLocator says, the part it
      # plays and any check.
      #: (Hash[String, untyped]) -> Hash[String, untyped]
      def new_member(options)
        member = located(options, { "path" => text(options["path"], "PATH") })
        opening = Models::AuthoredLocator.new(@project, Models::Member.new(member).locator).stored.starting_at
        (opening ? member.merge("starting_at" => opening) : member).merge(played(options))
      end

      # The part a new member plays, with the name and reason that justify it, each when given, as a plugin member
      # stores them too.
      #: (Hash[String, untyped]) -> Hash[String, untyped]
      def justified(options)
        Models::MemberJustification.new(options.slice("name", "reason")).check
        given = JUSTIFYING_OPTIONS.select { |field| options[field] }
        { "role" => text(options["role"], "--role"), **given.to_h { [it, text(options[it], "--#{it}")] } }
      end

      # The part a project member plays, as justified, and the check that enforces it when one is named.
      #: (Hash[String, untyped]) -> Hash[String, untyped]
      def played(options)
        role = justified(options)
        options["check"] ? role.merge("check" => text(options["check"], "--check")) : role
      end

      # The member's id and the lines it spans in its file now, so the agent sees what it located.
      #: (Hash[String, untyped]) -> Hash[String, untyped]
      def span(member)
        { "id" => Models::Member.new(member).id }
          .merge(snapshot(Models::Member.new(member).locator).lines)
      end

      # Points an existing member at a new place (a narrower passage, a renamed heading, an anchor that was
      # lost, or with --path a file that was renamed) without taking it out of the map, so it keeps its key and
      # its audit.
      #: (String, Hash[String, untyped]) -> untyped
      def move_member(id, options)
        map = @principles.find(id)
        old = map.member(text(options["member"], "MEMBER"))
        member = located(options, { "path" => new_path(options, old) })
        moved = span(member).merge(member)
        write_map(map.moving(Models::Member.new(old).id, member)) do |printed|
          map_result.member_moved(printed, from: Models::Member.new(old).id, moved: moved)
        end
      end

      # The path --path names, or else the member's own.
      #: (Hash[String, untyped], Hash[String, untyped]) -> String
      def new_path(options, old)
        options["path"] ? text(options["path"], "--path") : old.fetch("path")
      end

      #: (String, Hash[String, untyped]) -> untyped
      def remove_member(id, options)
        map = @principles.find(id)
        target = text(options["member"], "MEMBER")
        write_map(map.removing(target)) { |printed| map_result.member_removed(printed, removed: target) }
      end

      # The member's place in its file from --section, --starting-at and --ending-at, checked to resolve.
      #: (Hash[String, untyped], Hash[String, untyped]) -> Hash[String, untyped]
      def located(options, member)
        LOCATION_OPTIONS.each { |key, flag| member[key] = text(options[key], flag) if options[key] }
        place = Models::Member.new(member)
        place.check_location
        @project.locate_for_authoring(place.locator)
        member
      end
    end
  end
end
