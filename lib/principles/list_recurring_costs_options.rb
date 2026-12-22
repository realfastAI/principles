# typed: strict
# frozen_string_literal: true

require "time"
require_relative "invocation_options"

module Principles
  # The options choosing what list-recurring-costs prints, --calls, --refusals-per-audit or --short, and the window it
  # reads, --since with --refusals-per-audit or --calls, and what is wrong with them as given, which CommandLine
  # refuses as a usage error.
  class ListRecurringCostsOptions
    COMMAND = "list-recurring-costs"

    #: (InvocationOptions) -> void
    def initialize(options)
      @since = options.value("since") #: String?
      @calls = !options.value("calls").nil? #: bool
      @short = !options.value("short").nil? #: bool
      @refusals = !options.value("refusals_per_audit").nil? #: bool
      freeze
    end

    # What is wrong with the options as given, or nil when they fit.
    #: () -> String?
    def fault = calls_fault || since_fault

    private

    # --calls beside another option that prints something else, so one of them would be dropped without a word.
    #: () -> String?
    def calls_fault
      return unless @calls
      return "--calls lists the calls behind one row, which --short does not print; give one of the two" if @short
      return unless @refusals

      "--calls lists the calls behind one line --refusals-per-audit prints, not its count; give one of the two"
    end

    # What is wrong with --since, or nil when it fits: the rows read the last 7 days and say so, so a start given to
    # them would be dropped without a word, and a time that cannot be read starts no window.
    #: () -> String?
    def since_fault
      since = @since or return
      unless @refusals || @calls
        return "--since starts the window of --refusals-per-audit and --calls; give it with one of them"
      end

      Time.iso8601(since)
      nil
    rescue ArgumentError
      "--since takes a time with its zone, such as 2026-12-11T09:04:39Z or 2026-12-11T14:34:39+05:30, " \
      "not #{since.inspect}"
    end
  end
end
