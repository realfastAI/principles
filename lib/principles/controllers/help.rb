# typed: strict
# frozen_string_literal: true

require_relative "../models/command_steps"
require_relative "../models/principle_package"
require_relative "../models/project"
require_relative "command"
require_relative "../views/help"
require_relative "../views/packages_here"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # --help: reads every command's steps through the model and hands the help view the plain values it prints.
    class Help
      PI_SECTIONS = {
        "show-meta-principle-passage" => "learn-what-a-command-does/place-the-passage-for-pi",
        "list-candidate-files" => "learn-what-a-command-does/survey-local-pi-resources",
        "show-principle" => "learn-what-a-command-does/read-local-pi-load-estimates",
        "show-carrier-practices" => "learn-what-a-command-does/read-pi-edit-practices"
      }.freeze #: Hash[String, String]

      # project_lookup is lazy: only a page with a Pi section needs a project, and only for a non-Pi caller.
      #: (tool: RunningTool, ?steps: Models::CommandSteps, ?project_lookup: (^() -> Models::Project)?) -> void
      def initialize(tool:, steps: Models::CommandSteps.load, project_lookup: nil)
        @tool = tool
        @steps = steps
        @project_lookup = project_lookup
      end

      #: () -> String
      def overview
        pi_help = pi_help_applies?
        groups = @steps.groups.map do |group|
          entries = @steps.in_group(group.id, pi_help:).map { |command| [command.usage, command.summary] }
          [group.heading, entries]
        end
        Views::Help::Overview.new(version: @tool.version, groups: groups, executable: @tool.executable)
                             .to_s(pi_placement: pi_help)
      end

      # The page for the named command, or nil when there is no such command.
      #: (String, ?pi_placement: bool?) -> String?
      def command(name, pi_placement: nil)
        command = @steps.command(name)
        return unless command

        Views::Help::CommandPage.new(usage: command.usage, prompt: command.help, writes: @steps.writes(command),
                                     steps: command.steps.map { |step| page_step(command, step) },
                                     executable: @tool.executable)
                                .to_s(pi_section: pi_section(name, pi_placement), packages: packages_here)
      end

      private

      #: () -> String
      def packages_here = Views::PackagesHere.new(Models::PrinciplePackage.shipped_folders).to_s

      #: (String, bool?) -> String?
      def pi_section(name, include_pi)
        section = PI_SECTIONS[name] or return

        section if include_pi.nil? ? pi_help_applies? : include_pi
      end

      # Help still works without a readable project; a Pi caller does not need a project to ask for Pi help.
      #: () -> bool
      def pi_help_applies?
        @tool.runs_from.reports_run_by_pi_extension? || pi_folder_in_project?
      rescue Error, SystemCallError
        false
      end

      # Whether the project help is asked in has its own root .pi folder; false without a readable project.
      #: () -> bool
      def pi_folder_in_project?
        project = @project_lookup&.call or return false

        project.pi.local?
      end

      #: (Models::CommandSteps::Command, Models::CommandSteps::Step) -> Views::Help::Step
      def page_step(command, step)
        branches = step.branches.map do |branch|
          [branch.condition, command.steps.index(command.find(branch.to)).to_i + 1] #: [String, Integer]
        end
        Views::Help::Step.new(agent: step.agent?, does: step.does, handover: page_handover(step.handover),
                              branches: branches)
      end

      #: (Models::CommandSteps::Handover) -> Views::Help::Handover
      def page_handover(handover)
        target = handover.answer_with
        Views::Help::Handover.new(checks: handover.checks, cannot_check: handover.cannot_check,
                                  then_run: handover.answer_usage || (target && @steps.command(target)&.usage),
                                  then_run_when: handover.answer_when)
      end
    end
  end
end
