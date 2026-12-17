# typed: strict
# frozen_string_literal: true

require_relative "invocation_options"

module Principles
  # The options choosing what submit-answer does to an audit record's format, --raise-format or --keep-format, and
  # what is wrong with them as given, which CommandLine refuses as a usage error.
  class RecordFormatOptions
    #: (InvocationOptions) -> void
    def initialize(options)
      @raise = !options.value("raise_format").nil? #: bool
      @keep = !options.value("keep_format").nil? #: bool
      freeze
    end

    # What is wrong with the options as given, or nil when they fit.
    #: () -> String?
    def fault
      "--raise-format raises the audit record's format and --keep-format avoids that; give one" if @raise && @keep
    end
  end
end
