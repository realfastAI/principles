# typed: strict
# frozen_string_literal: true

require_relative "shell_commands"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The principles commands a shell command runs, wherever each stands in it, so a refusal its output shows can be
    # told from one it only read back, and named by what could have given it (061). principles run by a script, or by
    # a here-document, is not told, since the command names only what runs that.
    class PrinciplesRuns
      # What a command holds when it may run principles, told before its words are read, since most commands do not.
      NAMED = %r{principles(?![\w/-])} #: Regexp

      # principles, by name or by a path to it.
      PRINCIPLES = %r{\A(?:.*/)?principles\z}m #: Regexp

      # What stands before the program a command runs: the shell's own words, and the programs that run another.
      LAUNCHERS = %w[! { do then else elif if while until time exec command export local readonly
                     env nohup timeout xargs bundle ruby].freeze #: Array[String]

      # An option or a number given to one of them, and an option whose value is a word of its own.
      LAUNCHER_ARGUMENT = /\A(?:-.*|\d+[smh]?)\z/m #: Regexp
      VALUED_OPTIONS = %w[-I -r].freeze #: Array[String]

      # What asks where a program is rather than running it.
      LOOKUP = [%w[command -v], %w[command -V]].freeze #: Array[Array[String]]

      ASSIGNMENT = /\A([A-Za-z_]\w*)=(.*)\z/m #: Regexp
      VARIABLE = /\A\$(?:\{=?)?([A-Za-z_]\w*)\}?\z/ #: Regexp

      # The shells that run the text after their -c.
      SHELLS = %w[bash sh zsh].freeze #: Array[String]

      # subcommands are principles' own, which a name may hold.
      #: (String, subcommands: Array[String]) -> void
      def initialize(command, subcommands:)
        @command = (command if NAMED.match?(command)) #: String?
        @subcommands = subcommands
        freeze
      end

      # Each principles command run, once, in the order run, joined by " + ", since which of them gave a refusal
      # cannot be told (053 P3); nil when none is.
      #: () -> String?
      def name
        command = @command or return
        runs = runs_in(command, {}).uniq
        runs.join(" + ") if runs.any?
      end

      private

      # What each command in a shell text runs of principles, knowing the variables set before it.
      #: (String, Hash[String, String]) -> Array[String]
      def runs_in(text, variables) = ShellCommands.in(text).flat_map { runs_of(it, variables) }

      # What one command runs of principles, past the words that launch it. A variable is put in place of its name, or
      # nothing when it was not set here, and then forgotten there, since one set from itself would never end.
      #: (Array[String], Hash[String, String]) -> Array[String]
      def runs_of(words, variables)
        first, *rest = words
        return [] if first.nil? || LOOKUP.include?(words.first(2))

        variable = first[VARIABLE, 1]
        return runs_of([*variables[variable].to_s.split, *rest], variables.except(variable)) if variable
        return runs_of(rest.drop(1), variables) if VALUED_OPTIONS.include?(first)

        launches?(first, variables) ? runs_of(rest, variables) : run_by(first, rest, variables)
      end

      # What a program runs of principles: itself, or the text a shell is given after -c. A for loop's opening is none.
      #: (String, Array[String], Hash[String, String]) -> Array[String]
      def run_by(program, arguments, variables)
        return named(arguments, variables) if PRINCIPLES.match?(program)
        return listed(arguments, variables) if program == "for"

        given = arguments.index { it.match?(/\A-\w*c\z/) } if SHELLS.include?(basename(program))
        given ? runs_in(arguments[given + 1].to_s, variables) : []
      end

      # Whether a word stands before the program run; one that sets a variable is kept for the commands after it.
      #: (String, Hash[String, String]) -> bool
      def launches?(word, variables)
        name, value = ASSIGNMENT.match(word)&.captures
        variables[name] = value.to_s if name
        !name.nil? || LAUNCHERS.include?(basename(word)) || LAUNCHER_ARGUMENT.match?(word)
      end

      # Keeps what a for loop lists as its variable's value, for the commands in its body; the loop's opening runs none.
      #: (Array[String], Hash[String, String]) -> Array[String]
      def listed(words, variables)
        variable, _in, *values = words
        variables[variable.to_s] = values.join(" ")
        []
      end

      # Each principles command the arguments name, or principles without it when that is not one of its own.
      #: (Array[String], Hash[String, String]) -> Array[String]
      def named(arguments, variables)
        project = arguments.index("--project")
        given = project ? arguments.take(project) + arguments.drop(project + 2) : arguments
        names = first_words(given.reject { it.start_with?("-") }, variables) & @subcommands
        names.empty? ? ["principles, other subcommand"] : names.map { "principles #{it}" }
      end

      # The words that may be a command's first argument: each that the variables standing first hold, then the word
      # after them.
      #: (Array[String], Hash[String, String]) -> Array[String]
      def first_words(words, variables)
        held = words.take_while { VARIABLE.match?(it) }
        [*held.flat_map { variables[it[VARIABLE, 1].to_s].to_s.split }, *words[held.size]]
      end

      #: (String) -> String
      def basename(path) = path.split("/").last.to_s
    end
  end
end
