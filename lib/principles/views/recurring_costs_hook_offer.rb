# typed: strict
# frozen_string_literal: true

require_relative "invocation"
require_relative "prompts"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # The offer of the hook entry that points to the costs that recurred, to a project that wired the other entries by
    # hand before there was one: the meta-principle's full audit and turn-on-transcript-reading make it.
    class RecurringCostsHookOffer
      #: (Invocation) -> void
      def initialize(invocation)
        @invocation = invocation
        freeze
      end

      # text, then the offer when it is due, else text alone.
      #: (String, due: bool) -> String
      def after(text, due:)
        return text unless due

        offer = Prompts.text("set-principles-up/offer-the-recurring-costs-hook",
                             command: @invocation.in_project("show-hook-setup"))
        "#{text}\n#{offer}"
      end
    end
  end
end
