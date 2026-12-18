# typed: strict
# frozen_string_literal: true

require_relative "invocation_options"

module Principles
  # The options turn-on-request-logging takes together, --for-user and --max-gb, and what is wrong with them as given,
  # which CommandLine refuses as a usage error.
  class TurnOnRequestLoggingOptions
    #: (InvocationOptions) -> void
    def initialize(options)
      @for_user = !options.value("for_user").nil? #: bool
      @max_gb = !options.value("max_gb").nil? #: bool
      freeze
    end

    # What is wrong with the options as given, or nil when they fit.
    #: () -> String?
    def fault
      return unless @for_user && @max_gb

      "--max-gb limits this project's own log, and only a project's log has a size limit; leave it out with --for-user"
    end
  end
end
