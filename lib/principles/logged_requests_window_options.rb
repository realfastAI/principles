# typed: strict
# frozen_string_literal: true

require_relative "invocation_options"

module Principles
  # The option choosing which logged requests start-audit's logged_requests part reads, --logged-requests, and what
  # is wrong with it as given, which CommandLine refuses as a usage error. Scanning every logged request took 82 s on
  # a 1.86 GB log (037), so the agent chooses how much the part reads.
  class LoggedRequestsWindowOptions
    # The part whose logged requests --logged-requests chooses.
    PART = "logged_requests" #: String
    # Each window of logged requests --logged-requests reads, by its value, and what it reads.
    WINDOWS = { "since-last-audit" => "the requests logged since the principle's last completed audit",
                "all" => "every logged request" }.freeze #: Hash[String, String]

    #: (InvocationOptions) -> void
    def initialize(options)
      @window = options.value("logged_requests") #: String?
      @parts = options.value("part") || [] #: Array[String]
      freeze
    end

    # What is wrong with the option as given: beside anything but the logged_requests part alone, or naming a window
    # WINDOWS does not list; nil when it fits or is not given.
    #: () -> String?
    def fault
      window = @window or return
      unless @parts == [PART]
        return "--logged-requests chooses which logged requests --part #{PART} reads; give it beside --part #{PART}"
      end
      return if WINDOWS.key?(window)

      "--logged-requests takes #{WINDOWS.map { |name, reads| "#{name}, #{reads}" }.join(", or ")}, not #{window}"
    end
  end
end
