# typed: strict
# frozen_string_literal: true

require_relative "command"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # The writes that change what an existing member's entry in the committed member map says of it, apart from where
    # it is: the part it plays and the check that enforces it. MemberEntries runs each command and hands it here, so a
    # near-miss member id is repaired as for every member command.
    class MemberEntryChanges < Command
      # Each command and the method that runs it.
      COMMANDS = {
        "change-member-role" => :change_member_role, "change-member-name" => :change_member_name,
        "change-member-reason" => :change_member_reason,
        "change-member-check" => :change_member_check,
        "remove-member-check" => :remove_member_check
      }.freeze #: Hash[String, Symbol]

      #: (String, String, Hash[String, untyped]) -> untyped
      def call(command, id, options) = send(COMMANDS.fetch(command), id, options)

      private

      #: (String, Hash[String, untyped]) -> untyped
      def change_member_role(id, options) = change_field(id, options, "role")

      # Renames a member for display; its id and key stay, since commands never find a member by its name.
      #: (String, Hash[String, untyped]) -> untyped
      def change_member_name(id, options) = change_field(id, options, "name")

      # Rewrites why a member's carrier puts its principle in context, as an audit that shows the reason false asks.
      #: (String, Hash[String, untyped]) -> untyped
      def change_member_reason(id, options) = change_field(id, options, "reason")

      # Replaces what the member's entry says in field with the value its option of that name gives.
      #: (String, Hash[String, untyped], String) -> untyped
      def change_field(id, options, field)
        map = @principles.find(id)
        target = Models::Member.new(map.member(text(options["member"], "MEMBER"))).id
        value = text(options[field], "--#{field}")
        write_map(map.saying(target, field, value), options) do |printed|
          map_result.entry_changed(printed, member: target, field: field, value: value)
        end
      end

      # Names the command that enforces a member, which the audit asks the agent to run.
      #: (String, Hash[String, untyped]) -> untyped
      def change_member_check(id, options)
        map = @principles.find(id)
        target = Models::Member.new(map.member(text(options["member"], "MEMBER"))).id
        check = text(options["check"], "--check")
        changed = map.changing_check(target, check)
        hidden = Models::Member.new(changed.member(target)).check_hidden_characters
        write_map(changed) { |printed| map_result.check_changed(printed, member: target, hidden: hidden) }
      end

      #: (String, Hash[String, untyped]) -> untyped
      def remove_member_check(id, options)
        map = @principles.find(id)
        target = Models::Member.new(map.member(text(options["member"], "MEMBER"))).id
        write_map(map.removing_check(target)) do |printed|
          map_result.member_replaced(printed, done: "Removed the check of #{target}; the audit no longer asks for " \
                                                    "its result.")
        end
      end
    end
  end
end
