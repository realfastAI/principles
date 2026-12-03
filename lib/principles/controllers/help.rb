# typed: strict
# frozen_string_literal: true

require_relative "../models/command_steps"
require_relative "command"
require_relative "../views/help"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # --help: reads every command's steps through the model and hands the help view the plain values it prints.
    class Help
      # tool is the running tool. Only the overview reads its version, which the command line reads from the build
      # or the checkout; its executable heads each command's page and starts the command it says to run next.
      #: (tool: RunningTool, ?steps: Models::CommandSteps) -> void
      def initialize(tool:, steps: Models::CommandSteps.load)
        @tool = tool
        @steps = steps
      end

      #: () -> String
      def overview
        groups = @steps.groups.map do |group|
          entries = @steps.commands.select { |command| command.group == group.id }
                          .map { |command| [command.usage, command.summary] }
          [group.heading, entries]
        end
        Views::Help::Overview.new(version: @tool.version, groups: groups, executable: @tool.executable).to_s
      end

      # The page for the named command, or nil when there is no such command.
      #: (String) -> String?
      def command(name)
        command = @steps.command(name)
        return unless command

        Views::Help::CommandPage.new(usage: command.usage, prompt: command.help, writes: @steps.writes(command),
                                     steps: command.steps.map { |step| page_step(command, step) },
                                     executable: @tool.executable).to_s
      end

      private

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
