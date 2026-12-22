# typed: strict
# frozen_string_literal: true

require_relative "shell_word"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # How the running tool is invoked, so a printed command names the executable and project that are
    # running now. A controller builds it for each run; a view uses it to print commands, and it is never
    # stored (alpha 008 friction 16).
    class Invocation
      #: String
      attr_reader :executable
      #: String
      attr_reader :project

      # named says whether each command names the project; without_project leaves it out. temp_directory is the
      # folder a printed next step saves an answer in: the project's ignored tmp/ when it has one, else the temporary
      # folder the running tool was given.
      #: (executable: String, project: String, temp_directory: String, ?named: bool) -> void
      def initialize(executable:, project:, temp_directory:, named: true)
        @executable = executable
        @project = project
        @temp_directory = temp_directory
        @named = named
        freeze
      end

      # The same invocation, its commands leaving out --project, for output that names the project once and whose
      # commands run from there, as list-member-problems --short's stderr does.
      #: () -> Invocation
      def without_project
        Invocation.new(executable: @executable, project: @project, temp_directory: @temp_directory, named: false)
      end

      # The same invocation, its commands naming executable instead.
      #: (String) -> Invocation
      def run_by(executable)
        Invocation.new(executable:, project: @project, temp_directory: @temp_directory, named: @named)
      end

      # Whether each command names the project.
      #: () -> bool
      def named? = @named

      # The project as a shell word, as --project gives it.
      #: () -> String
      def project_word = shell_word(@project)

      # A command to run in this project, which it names right after the executable, as model repairs do.
      # Each value is shell-quoted, because ids, paths and headings come from project files that anyone may have
      # written. options are flags with their values, such as
      # ["--starting-at", text], quoted the same way. usage is this tool's own placeholder text, such as
      # "--section HEADING", left for the agent to fill and never quoted. When a value starts with "-", as a
      # path may, every option comes first and "--" ends them, so the value is not read as an option.
      #: (String, *String, ?options: Array[String], ?usage: String?) -> String
      def in_project(command, *values, options: [], usage: nil) = listed_in_project(command, values, options:, usage:)

      # The command that starts principle_id's full audit in this project, printing its index with every part the agent
      # judges from, so the agent waits for the request once.
      #: (String) -> String
      def full_audit(principle_id) = in_project("start-audit", principle_id, options: ["--as", "read-to-judge"])

      # The command that answers request request_id in this project: from file, the --file value an answer was
      # checked from, as given, or before there is one, from a FILE the agent names. short adds --short, for an answer
      # whose short result holds every next step, as an acknowledgement's does.
      #: (String, ?file: String?, ?short: bool) -> String
      def submit_answer(request_id, file: nil, short: false)
        flags = short ? ["--short"] : []
        return in_project("submit-answer", request_id, options: flags, usage: "--file FILE") unless file

        in_project("submit-answer", request_id, options: [*flags, "--file", file])
      end

      # The command that checks the answer to request request_id saved in file, or before there is one in a FILE the
      # agent names, writing nothing, printing its verdict as lines that end on the command that submits it.
      #: (String, ?file: String?) -> String
      def check_answer(request_id, file: nil)
        return in_project("show-answer-check", request_id, options: ["--short"], usage: "--file FILE") unless file

        in_project("show-answer-check", request_id, options: ["--short", "--file", file])
      end

      # The file to save an answer for principle_id in, by its full path in temp_directory, so every shell that runs
      # the printed commands names the same file: a sandboxed and an unsandboxed one read $TMPDIR as different
      # folders. An answer to a request in phase is named by the request's principle and phase alone, not its id, so a
      # request printed again after HEAD moved, with a new id, names the file the first one saved to.
      #: (String, ?String?) -> String
      def answer_file(principle_id, phase = nil)
        "#{@temp_directory.chomp("/")}/#{self.class.answer_name(principle_id, phase)}"
      end

      # The name of the file an answer for principle_id in phase is saved in, the one owner of its shape.
      #: (String, ?String?) -> String
      def self.answer_name(principle_id, phase = nil)
        "principles-#{[principle_id, phase].compact.join(".")}-answer.json"
      end

      # The same command, its values given as one list, as a refusal's repair command holds them.
      #: (String, Array[String], ?options: Array[String], ?usage: String?) -> String
      def listed_in_project(command, values, options: [], usage: nil)
        flags = options.map { |value| shell_word(value) }
        words = values.map { |value| shell_word(value) }
        if values.any? { |value| value.start_with?("-") }
          return [@executable, named_project, command, *flags, usage, "--", *words].compact.join(" ")
        end

        [@executable, named_project, command, *words, *flags, usage].compact.join(" ")
      end

      # The command as the agent gave it, for a repair that has it run again: options are its own by their keys, in the
      # order given, a flag's value being true and a repeated option's a list.
      #: (String, Array[String], Hash[String, untyped]) -> String
      def repeating(command, values, options)
        words = options.flat_map do |key, value|
          flag = "--#{key.tr("_", "-")}"
          value == true ? [flag] : Array(value).flat_map { [flag, it] }
        end
        listed_in_project(command, values, options: words)
      end

      #: () -> String
      def project_option
        "--project #{shell_word(@project)}"
      end

      # What each command starts with: the executable, then --project and the project unless they are left out.
      #: () -> String
      def prefix = [@executable, named_project].compact.join(" ")

      private

      # --project and the project, or nil when the commands leave it out.
      #: () -> String?
      def named_project = @named ? project_option : nil

      #: (String) -> String
      def shell_word(value) = ShellWord.new(value).to_s
    end
  end
end
