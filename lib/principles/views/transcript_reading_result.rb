# typed: strict
# frozen_string_literal: true

require_relative "invocation"
require_relative "recurring_costs_hook_offer"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # What turning transcript reading on or off did.
    class TranscriptReadingResult
      #: (Invocation) -> void
      def initialize(invocation)
        @invocation = invocation
        freeze
      end

      # wired_without_recurring_costs says the project wired the other hook entries by hand, without the one that
      # points to these costs.
      #: (wrote: Array[String], wired_without_recurring_costs: bool) -> Hash[String, untyped]
      def turned_on(wrote:, wired_without_recurring_costs:)
        now_read = "Tell your person that principles now reads this project's Claude Code transcripts, " \
                   "printing only kinds of cost, counts, times, program names and session ids, and that they " \
                   "can withdraw it with #{@invocation.in_project("turn-off-transcript-reading")}. " \
                   "To read the recurring costs: #{@invocation.in_project("list-recurring-costs")}"
        next_action = RecurringCostsHookOffer.new(@invocation).after(now_read, due: wired_without_recurring_costs)
        { "status" => "transcript_reading_on", "wrote" => wrote, "next_action" => next_action }
      end

      #: (removed: Array[String]) -> Hash[String, untyped]
      def turned_off(removed:)
        { "status" => "transcript_reading_off", "wrote" => [], "removed" => removed,
          "next_action" => "Tell your person that principles no longer reads this project's transcripts." }
      end
    end
  end
end
