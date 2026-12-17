# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../models/carrier_edit_input"
require_relative "../models/carrier_pages_shown"
require_relative "../views/carrier_edit_denial"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # report-before-carrier-edit, which a PreToolUse hook on Edit, Write and Bash runs: the first edit of each carrier
    # kind in a context, a session's main thread or one of its subagents, by either tool, is denied once, its reason
    # carrying that kind's check, and every other call goes through with nothing printed. It exits 0 whatever it reads.
    class CarrierEditReport < Command
      #: (String, String?, Hash[String, untyped]) -> untyped
      def call(command, _id, options)
        naming_the_executable do
          unknown(command) unless command == "report-before-carrier-edit"

          reported(Models::CarrierEditInput.new(options["stdin"].to_s, @project,
                                                running_in_pi: @tool.runs_from.reports_run_by_pi_extension?))
        end
      end

      private

      #: (Models::CarrierEditInput) -> Views::Lines
      def reported(input)
        view = Views::CarrierEditDenial.new(page_invocation(input))
        context = input.context
        return Views::CarrierEditDenial::NOTHING unless context

        shown = Models::CarrierPagesShown.new(@tool.temp_directory)
        kind = input.kinds.find { shown.point_now?(context, it) }
        kind ? view.denied(kind) : Views::CarrierEditDenial::NOTHING
      end

      # The invocation the page command is named by: this run's, unless it runs from a checkout of this tool's source
      # by full path and the call runs in another, such as a git worktree, whose own entry point it then names, since
      # an agent there was refused the path outside it (039). The bare principles runs in any checkout.
      #: (Models::CarrierEditInput) -> Views::Invocation
      def page_invocation(input)
        running = invocation.without_project
        entry_point = input.checkout_entry_point
        return running if entry_point.nil? || running.executable == RunningTool::ON_PATH

        running.run_by("ruby #{Shellwords.escape(entry_point)}")
      end
    end
  end
end
