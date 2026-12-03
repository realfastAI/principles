# typed: strict
# frozen_string_literal: true

require_relative "../models/command_steps"
require_relative "../views/workflow_diagram"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # The docs page drawing every command's steps and where each leads, which rake diagram writes. It reads only the
    # command steps, so drawing it needs no running tool.
    class CommandWorkflowDiagram
      #: (?steps: Models::CommandSteps) -> void
      def initialize(steps: Models::CommandSteps.load)
        @steps = steps
      end

      #: () -> String
      def to_s
        commands = @steps.commands.map do |command|
          nodes = command.steps.map do |step|
            Views::WorkflowDiagram::Node.new(key: key(command, step), label: step.id, agent: step.agent?)
          end
          [command.usage, nodes] #: [String, Array[Views::WorkflowDiagram::Node]]
        end
        Views::WorkflowDiagram.new(commands: commands, edges: @steps.commands.flat_map { |command| edges(command) })
                              .to_s
      end

      private

      # Each step's edges: to each branch with its condition, to the step after it, or to the first step of
      # the command the agent answers with.
      #: (Models::CommandSteps::Command) -> Array[Views::WorkflowDiagram::Edge]
      def edges(command)
        command.steps.flat_map do |step|
          inside = command.successors(step).each_with_index.map do |successor, index|
            Views::WorkflowDiagram::Edge.new(from: key(command, step), to: key(command, successor),
                                             label: step.branches[index]&.condition)
          end
          [*inside, *handover(command, step)]
        end
      end

      #: (Models::CommandSteps::Command, Models::CommandSteps::Step) -> Array[Views::WorkflowDiagram::Edge]
      def handover(command, step)
        target = step.handover.answer_with
        answered = target && @steps.command(target)
        return [] unless target && answered

        [Views::WorkflowDiagram::Edge.new(from: key(command, step), to: key(answered, answered.steps.fetch(0)),
                                          label: target, handover: true)]
      end

      # A step's Mermaid id: its command's and its own position, since step ids repeat across commands.
      #: (Models::CommandSteps::Command, Models::CommandSteps::Step) -> String
      def key(command, step)
        "c#{@steps.commands.index(command)}s#{command.steps.index(step)}"
      end
    end
  end
end
