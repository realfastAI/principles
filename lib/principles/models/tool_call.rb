# typed: strict
# frozen_string_literal: true

require "digest"
require "json"
require_relative "bash_program"
require_relative "principles_runs"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # One tool call an agent made, as its transcript records it: the tool, when, and a digest of its input, which
    # tells an identical call again from a different one without keeping the input. It keeps only a shell command that
    # names principles, read when a result shows a refusal: reading each as it came took a fifth of the week's read.
    class ToolCall
      # The host's own tools, which a row may name.
      TOOLS = %w[Bash Read Edit Write Grep Glob Monitor TaskOutput TaskStop TaskCreate TaskUpdate TaskList TaskGet
                 Agent SendMessage AskUserQuestion WebFetch WebSearch NotebookEdit ToolSearch Skill
                 ListAgents].freeze #: Array[String]

      # The exit codes by which a program answers the question asked of it rather than fails: no from grep, rg,
      # test and diff, and problems found from list-member-problems (047 R5).
      ANSWERING_EXITS = { "grep" => [1], "rg" => [1], "test" => [1], "diff" => [1],
                          "principles list-member-problems" => [3, 4] }.freeze #: Hash[String, Array[Integer]]

      # What a call waits on when its wait was asked for: a shell sleep or an until or while loop, a monitor, a
      # background task or subagent, or the person's answer (047 R5).
      DELIBERATE_WAITS = %w[sleep until while Monitor TaskOutput Agent AskUserQuestion].freeze #: Array[String]

      #: String
      attr_reader :id, :tool, :digest, :program
      #: Time
      attr_reader :at
      # The principles command whose output this call piped into a script, or nil.
      #: String?
      attr_reader :scripted_over

      # Each tool call in an assistant record's content; subcommands are principles' own, which a row may name.
      #: (Array[untyped], Time, subcommands: Array[String]) -> Array[ToolCall]
      def self.in(content, at, subcommands:)
        content.filter_map do |part|
          next unless part.is_a?(Hash) && part["type"] == "tool_use"

          new(id: part["id"].to_s, tool: part["name"].to_s, input: part["input"], at:, subcommands:)
        end
      end

      #: (id: String, tool: String, input: untyped, at: Time, subcommands: Array[String]) -> void
      def initialize(id:, tool:, input:, at:, subcommands:)
        @id = id
        @tool = tool
        @at = at
        @digest = Digest::SHA256.hexdigest(JSON.generate([tool, input])) #: String
        @program = named(input, subcommands) #: String
        @scripted_over = shell(input, subcommands)&.scripted #: String?
        @principles = PrinciplesRuns.new(command(input), subcommands:) #: PrinciplesRuns
        freeze
      end

      # Each principles command this call ran, wherever it stood in it, as PrinciplesRuns names them; nil when none.
      #: () -> String?
      def principles = @principles.name

      # Whether waiting on this call was asked for, rather than time lost.
      #: () -> bool
      def deliberate_wait? = DELIBERATE_WAITS.include?(@program)

      # Whether the program this call ran answers with exit code rather than failing by it.
      #: (Integer) -> bool
      def answering_exit?(code) = ANSWERING_EXITS.fetch(@program, []).include?(code)

      private

      # What made the call, as a row names it: the program a shell command runs, or the host's tool.
      #: (untyped, Array[String]) -> String
      def named(input, subcommands)
        shell = shell(input, subcommands)
        return shell.name if shell

        TOOLS.include?(@tool) ? @tool : "other tool"
      end

      # The shell command a Bash call ran; nil for another tool.
      #: (untyped, Array[String]) -> BashProgram?
      def shell(input, subcommands)
        BashProgram.new(command(input), subcommands:) if shell?(input)
      end

      #: (untyped) -> bool
      def shell?(input) = @tool == "Bash" && input.is_a?(Hash)

      # The text a Bash call runs, empty for another tool's.
      #: (untyped) -> String
      def command(input) = shell?(input) ? input.fetch("command", "").to_s : ""
    end
  end
end
