# typed: strict
# frozen_string_literal: true

require_relative "invocation_options"

module Principles
  # The options choosing which form list-open-findings prints, --lines or --short, and what is wrong with them
  # as given, with the one finding a FINDING_ID selects, which CommandLine refuses as a usage error.
  class ListOpenFindingsOptions
    #: (InvocationOptions, ?finding_id: String?) -> void
    def initialize(options, finding_id: nil)
      @lines = !options.value("lines").nil? #: bool
      @short = !options.value("short").nil? #: bool
      @one_finding = !finding_id.nil? #: bool
      freeze
    end

    # What is wrong with the options as given, or nil when they fit.
    #: () -> String?
    def fault
      return "--lines and --short each print a different form of the list; give one" if @lines && @short

      return unless @short && @one_finding

      "--short counts every open finding, so it takes no FINDING_ID; give --lines to list that one"
    end
  end
end
