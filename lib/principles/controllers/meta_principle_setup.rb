# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "principle_listing"
require_relative "../models/entry_files"
require_relative "../models/meta_principle"
require_relative "../models/text_size"
require_relative "../views/meta_principle_result"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # Setting principles up: shows the map of the principle that keeps every other one held, and proposes its passage
    # for the agent to place with the user, since this tool writes none of the project's guidance; the
    # add-member it prints writes the map (T74). It takes no id, since the principle is the product's own.
    class MetaPrincipleSetup < Command
      #: (String, String?, Hash[String, untyped]) -> untyped
      def call(command, _id, _options)
        naming_the_executable do
          command == "show-meta-principle-passage" ? show_meta_principle_passage : unknown(command)
        end
      end

      private

      # Writes nothing: with no map, it shows the one the printed add-member creates with the passage as its first
      # member, so no memberless map waits while placement waits on an owner (T74). A map already there is shown as
      # the project holds it, since the id is its identity, and its members in an entry file are named for the agent
      # to judge whether one is the passage.
      #: () -> untyped
      def show_meta_principle_passage
        map = @principles.addable(Models::MetaPrinciple::ID)
        view = meta_principle_result
        pi_entry = pi_root_entry
        view.proposal(printed_principle(map), placement(view), map_in_project(map, pi_entry&.selected_path),
                      existing_principles: existing_principles, pi_placement: pi_placement(pi_entry))
            .merge("wrote" => [])
      end

      # map as the project holds it: whether it was there before this run, its members already in an entry file, and
      # whether principles is set up, its map having a member.
      #: (Models::Principle, String?) -> Views::MetaPrincipleResult::MapInProject
      def map_in_project(map, pi_path)
        entry_paths = Models::EntryFiles::PATHS | [pi_path].compact
        Views::MetaPrincipleResult::MapInProject.new(
          already_mapped: @principles.mapped?(map.id), members_in_entry_files: map.members.members_in(entry_paths),
          set_up: @principles.set_up?
        )
      end

      # The project's other principles, as list-principles lists them, which this principle's first audit keeps held.
      #: () -> Array[Hash[String, untyped]]
      def existing_principles = handed(PrincipleListing).rows(@principles.ids - [Models::MetaPrinciple::ID])

      # Where the passage can go: how this run was started and whether the hook runs in this session, the project's
      # entry files, and the passage.
      #: (Views::MetaPrincipleResult) -> Views::MetaPrincipleResult::Placement
      def placement(view)
        runs_from = @tool.runs_from
        Views::MetaPrincipleResult::Placement.new(
          runs_from: runs_from.to_s, session_start_hook_in_this_session: runs_from.session_start_hook_in_this_session?,
          entry_files: @project.entry_files.to_a, passage: passage(view),
          enabled_in_project_settings: enabling_line
        )
      end

      #: () -> Models::PiRootEntry?
      def pi_root_entry = @project.pi.root_entry(running_in_pi: @tool.runs_from.reports_run_by_pi_extension?)

      #: (Models::PiRootEntry?) -> Views::PiPassagePlacement?
      def pi_placement(entry)
        return unless entry

        Views::PiPassagePlacement.new(entry.to_h, selected_path: entry.selected_path)
      end

      # The project settings line enabling the plugin, by its path and literal opening, or nil.
      #: () -> Hash[String, String]?
      def enabling_line
        line = @project.harness.plugin_enabled_in_project_settings or return nil
        { "path" => line.path, "starting_at" => line.starting_at }
      end

      # The view of show-meta-principle-passage's result, with how its printed commands map the passage.
      #: () -> Views::MetaPrincipleResult
      def meta_principle_result
        Views::MetaPrincipleResult.new(invocation, passage_mapping,
                                       in_git: @history.inside_git?,
                                       pi_extension: @tool.runs_from.reports_run_by_pi_extension?)
      end

      # The passage member's heading and role, the role of a passage the project has that carries one of its steps,
      # and the role of any other place that has the principles checked.
      #: () -> Views::MetaPrincipleResult::PassageMapping
      def passage_mapping
        Views::MetaPrincipleResult::PassageMapping.new(heading: Models::MetaPrinciple::PASSAGE_HEADING,
                                                       role: Models::MetaPrinciple::PASSAGE_ROLE,
                                                       step_role: Models::MetaPrinciple::STEP_ROLE,
                                                       place_role: Models::MetaPrinciple::KEEPING_PLACE_ROLE)
      end

      # The passage's text, as the agent pastes it, with its size, which loads in every session (F9), and what it
      # presumes of a teammate without principles.
      #: (Views::MetaPrincipleResult) -> Views::MetaPrincipleResult::Passage
      def passage(view)
        text = view.passage
        size = Models::TextSize.new(text)
        Views::MetaPrincipleResult::Passage.new(text: text, bytes: size.bytes, estimated_tokens: size.estimated_tokens,
                                                presumes: view.presumes(size.estimated_tokens))
      end
    end
  end
end
