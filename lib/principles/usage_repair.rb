# typed: strict
# frozen_string_literal: true

require_relative "models/command_steps"
require_relative "models/principle_package"
require_relative "views/packages_here"

module Principles
  # The repair a usage refusal gives for the command it names.
  class UsageRepair
    # executable is the invocation it tells the agent to run --help with.
    #: (String, executable: String) -> void
    def initialize(name, executable:)
      @name = name
      @executable = executable
      freeze
    end

    # The command's usage, which names every option it takes, so a near-miss such as --heading for --section shows
    # beside the refusal, then where to see what each takes. The usage leaves out the executable, so it is not
    # read as a command to run as printed.
    #: () -> String
    def to_s
      usage = Models::CommandSteps.load.command(@name)&.usage or return "To see what it takes: #{help}"
      "Usage: #{usage}\nTo see what each takes: #{help}"
    end

    # The same where an argument is missing, with the packages show-port-steps could be given, when any came with this
    # copy: an agent told to port one may not know its path.
    #: () -> String
    def for_a_missing_argument
      return to_s unless @name == "show-port-steps"

      [to_s, Views::PackagesHere.new(Models::PrinciplePackage.shipped_folders).to_s].reject(&:empty?).join("\n")
    end

    private

    #: () -> String
    def help = "#{@executable} #{@name} --help"
  end
end
