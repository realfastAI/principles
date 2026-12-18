# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The program a shell command runs, named only from a fixed list, so a row can say what made a cost without
    # printing an argument, a path or a script's name: "git", "principles start-audit", or "other program" (047 R4).
    class BashProgram
      # The executables a row may name.
      EXECUTABLES = %w[git ruby bundle rake gh cat sed grep rg ls rm mv cp mkdir find head tail wc jq node python3
                       echo diff od sleep until while for timeout test awk sort uniq xargs touch chmod ln date stat du
                       open curl tar printf ast-grep ps bash sh zsh which npm npx pip3 make].freeze #: Array[String]

      # What opens a part of a command before the program it runs: a subshell or group, a condition, a timer, env or
      # a variable set for that program alone.
      OPENING = %r<\A(?:[({]\s*|if\s+|then\s+|(?:/usr/bin/)?time\s+(?:-p\s+)?|env\s+|exec\s+|
                       [A-Za-z_]\w*=\S*\s+)+>x #: Regexp

      # A part of a command that sets up the shell rather than running a program.
      SETUP = /\A(?:cd|export|set|local|unset|source|\.)\b|\A[A-Za-z_]\w*=\S*\z/ #: Regexp

      # principles run by name, by a path to its executable or through ruby, and its subcommand.
      PRINCIPLES = %r{\A(?:ruby\s+)?(?:\S*/)?principles\s+(?:--project\s+\S+\s+)?([a-z]+(?:-[a-z]+)+)} #: Regexp

      # A pipe into an interpreter, which runs a script over what came before it.
      INTERPRETER = /\|\s*(?:ruby|python3?|jq|node)\b/ #: Regexp

      # subcommands are principles' own commands, which a row may name.
      #: (String, subcommands: Array[String]) -> void
      def initialize(command, subcommands:)
        @command = command
        @subcommands = subcommands
        freeze
      end

      # The program the command runs first, past any part that only sets up the shell; or, when it runs more than
      # one principles command, each of those, joined by " + ", since which gave a refusal cannot be told (053 P3).
      #: () -> String
      def name
        commands = principles_commands
        commands.size > 1 ? commands.join(" + ") : first_program
      end

      # The principles command whose output a part of the command pipes into an interpreter, named as #name names
      # it; nil when no part does.
      #: () -> String?
      def scripted
        subcommand = parts.lazy.filter_map { it[PRINCIPLES, 1] if INTERPRETER.match?(it) }.first
        principles(subcommand) if subcommand
      end

      private

      #: () -> String
      def first_program
        part = first_part
        subcommand = part[PRINCIPLES, 1]
        return principles(subcommand) if subcommand

        executable = part.split(/\s+/).first.to_s.split("/").last.to_s
        EXECUTABLES.include?(executable) ? executable : "other program"
      end

      # Each principles command a part of the command runs, named as #name names it, once, in the order run.
      #: () -> Array[String]
      def principles_commands = parts.filter_map { it[PRINCIPLES, 1] }.map { principles(it) }.uniq

      #: () -> String
      def first_part = parts.find { !it.empty? && !SETUP.match?(it) }.to_s

      # Each part of the command run on its own, past what opens it.
      #: () -> Array[String]
      def parts = @command.split(/&&|\|\||;|\n/).map { it.strip.sub(OPENING, "") }

      #: (String) -> String
      def principles(subcommand)
        @subcommands.include?(subcommand) ? "principles #{subcommand}" : "principles, other subcommand"
      end
    end
  end
end
