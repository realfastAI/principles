# typed: strict
# frozen_string_literal: true

require "time"
require_relative "invocation_options"

module Principles
  # The options choosing the window list-recurring-costs reads, --since with --refusals-per-audit, and what is wrong
  # with them as given, which CommandLine refuses as a usage error.
  class ListRecurringCostsOptions
    COMMAND = "list-recurring-costs"

    #: (InvocationOptions) -> void
    def initialize(options)
      @since = options.value("since") #: String?
      @refusals = !options.value("refusals_per_audit").nil? #: bool
      freeze
    end

    # What is wrong with the options as given, or nil when they fit: the rows and calls read the last 7 days and say
    # so, so a start given to them would be dropped without a word, and a time that cannot be read starts no window.
    #: () -> String?
    def fault
      since = @since or return
      return "--since starts only --refusals-per-audit's window; give it with --refusals-per-audit" unless @refusals

      Time.iso8601(since)
      nil
    rescue ArgumentError
      "--since takes a time with its zone, such as 2026-12-11T09:04:39Z or 2026-12-11T14:34:39+05:30, " \
      "not #{since.inspect}"
    end
  end
end
