# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../models/principle_id_change"
require_relative "../views/principle_renamed"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # Runs change-principle-id, which renames a principle through Models::PrincipleIdChange.
    class PrincipleIdChange < Command
      #: (String, String?, Hash[String, untyped]) -> untyped
      def call(command, id, options)
        naming_the_executable do
          unknown(command) unless command == "change-principle-id"
          from = required_id(id)
          to = text(options["new_id"], "NEW_ID")
          @audit_records.refuse_newer(from, version: @tool.version)
          moved = Models::PrincipleIdChange.new(@principles, @audit_records, from: from, to: to).apply
          Views::PrincipleRenamed.new(invocation, in_git: @history.inside_git?).to_h(to, **moved)
        end
      end
    end
  end
end
