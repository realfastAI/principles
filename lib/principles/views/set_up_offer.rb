# typed: strict
# frozen_string_literal: true

require_relative "invocation"
require_relative "prompts"
require_relative "report_hooks_offer"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # The offer to set principles up that a completed audit adds while nothing in the project has every session check
    # the principles: the question the agent puts to its user and the command a yes runs, in a field of its own, since
    # a line among next_action's went unasked (019 F6), and with hooks, the hook entries that report between audits
    # after its next_action. The offer holds no state, so each later audit asks the same (019 F7).
    class SetUpOffer
      # pi_extension says the Pi extension runs this session's reports, so the question names the package line that
      # loads it in place of the plugin's setting.
      #: (Invocation, ?pi_extension: bool) -> void
      def initialize(invocation, pi_extension: false)
        @invocation = invocation
        @pi_extension = pi_extension
        freeze
      end

      # completed, a completed audit's result, with the offer.
      #: (Hash[String, untyped], hooks: bool) -> Hash[String, untyped]
      def added_to(completed, hooks:)
        offer = { "ask_the_user" => question, "on_yes" => @invocation.in_project("show-meta-principle-passage") }
        offered = completed.merge("set_up_offer" => offer)
        return offered unless hooks

        hooks_offer = ReportHooksOffer.new(@invocation).to_s
        offered.merge("next_action" => [completed.fetch("next_action"), hooks_offer].join("\n"))
      end

      private

      # The question, with why setting principles up matters.
      #: () -> String
      def question
        if @pi_extension
          return Prompts.text("set-principles-up/ask-to-set-principles-up-after-an-audit-in-pi",
                              why: Prompts.text("set-principles-up/why-set-principles-up-in-pi"))
        end

        Prompts.text("set-principles-up/ask-to-set-principles-up-after-an-audit",
                     why: Prompts.text("set-principles-up/why-set-principles-up"))
      end
    end
  end
end
