# typed: strict
# frozen_string_literal: true

require_relative "invocation_options"

module Principles
  # The option adding to what list-member-problems prints, --history, beside those that print another form, and what
  # is wrong with them as given, which CommandLine refuses as a usage error.
  class ListMemberProblemsOptions
    COMMAND = "list-member-problems"

    #: (InvocationOptions) -> void
    def initialize(options)
      @history = !options.value("history").nil? #: bool
      @short = !options.value("short").nil? #: bool
      @after_commit = !options.value("commits_after").nil? #: bool
      freeze
    end

    # What is wrong with the options as given, or nil when they fit: another form would drop the commits asked for
    # without a word.
    #: () -> String?
    def fault
      return unless @history
      return "--history adds commits to the JSON, which --short does not print; give one of the two" if @short
      return unless @after_commit

      "--history adds commits to the JSON, which --commits-after's hook output leaves out; give one of the two"
    end
  end
end
