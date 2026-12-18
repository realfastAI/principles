# typed: strict
# frozen_string_literal: true

require_relative "invocation_options"

module Principles
  # The options choosing which form show-answer-check prints, --as template or --short, and what is wrong with them as
  # given, which CommandLine refuses as a usage error.
  class ShowAnswerCheckOptions
    #: (InvocationOptions) -> void
    def initialize(options)
      @as = !options.value("as").nil? #: bool
      @short = !options.value("short").nil? #: bool
      freeze
    end

    # What is wrong with the options as given, or nil when they fit.
    #: () -> String?
    def fault
      "--as template prints the correction's answer to fill and --short the check's verdict; give one" if @as && @short
    end
  end
end
