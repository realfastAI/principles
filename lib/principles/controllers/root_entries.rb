# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../models/pi_root_entry"
require_relative "../views/root_entries"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # The root entry file each host is predicted to read, whole-root and independent of any survey selection, which
    # Survey hands it for list-candidate-files' root_entries.
    class RootEntries < Command
      # CommandRoutes routes only show-root-entries here: the entries, refused outside the Pi boundary.
      #: (String, String?, Hash[String, untyped]) -> untyped
      def call(_command, _id, _options)
        naming_the_executable do
          found = entries or raise Error.new("pi_project_needed", "show-root-entries applies only where Pi is in " \
                                                                  "use: this project has no root .pi/ folder, and " \
                                                                  "this run is not from the Pi extension.",
                                             "To survey this project's guidance instead: " \
                                             "#{@tool.executable} list-candidate-files")
          { "root_entries" => found.to_h, "next_action" => found.next_action, "wrote" => [] }
        end
      end

      # The entries, or nil outside the Pi boundary, where no Pi entry is predicted.
      #: () -> Views::RootEntries?
      def entries
        entry = @project.pi.root_entry(running_in_pi: @tool.runs_from.reports_run_by_pi_extension?)
        return unless entry

        claude_entry = @project.entry_files.to_a.fetch(0)
        Views::RootEntries.new(entry.to_h, precedence: Models::PiRootEntry::PATHS,
                                           claude_exists: claude_entry.fetch("exists"))
      end
    end
  end
end
