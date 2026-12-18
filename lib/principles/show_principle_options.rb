# typed: strict
# frozen_string_literal: true

require_relative "invocation_options"

module Principles
  # The options choosing what show-principle prints, every member or the one --member names, and what is wrong with
  # them as given, which CommandLine refuses as a usage error.
  class ShowPrincipleOptions
    COMMAND = "show-principle"
    # How a refusal of several --member options says to repair it.
    ONE_OR_NONE = "give one, or none for every member"
    # The refusal of --lines beside an option whose fields its lines leave out.
    LINES_ALONE = "--lines prints each member's id, lines and name alone, so it shows neither one member's " \
                  "judgements nor any member's loads; give --lines alone, or drop it"

    #: (InvocationOptions) -> void
    def initialize(options)
      @members = (options.value("member") || []).size #: Integer
      @loads = !options.value("loads").nil? #: bool
      @lines = !options.value("lines").nil? #: bool
      freeze
    end

    # What is wrong with the options as given, or nil when they fit: --member prints one member, so a second would be
    # dropped without a word, and so would --loads, which adds to the whole map; --lines prints neither.
    #: () -> String?
    def fault
      return LINES_ALONE if @lines && (@members.positive? || @loads)
      return "#{COMMAND} prints one member, but --member was given #{@members} times; #{ONE_OR_NONE}" if @members > 1
      return unless @loads && @members == 1

      "--loads adds when each member's file loads to the whole map, which --member does not print; drop --loads to " \
        "see one member, or --member to see every member's loads"
    end
  end
end
