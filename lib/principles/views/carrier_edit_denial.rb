# typed: strict
# frozen_string_literal: true

require "json"
require_relative "invocation"
require_relative "prompts"
require_relative "problem_lines"
require_relative "carrier_practices_page"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # report-before-carrier-edit's output: the PreToolUse hook's JSON denying an edit once, its reason carrying the
    # kind's check, then the host's guidance as a URL to search, since it is long (048), then its practices page for
    # where the host cannot be reached or says nothing, and saying the same edit retried goes through, since a
    # denial's reason reaches the model before it retries, where added context arrives only after the tool ran; or
    # nothing, which lets the edit through. The check is inline so the retry needs no page read, which cost 2-5 calls
    # and 12-26 s for no measured gain (039).
    class CarrierEditDenial
      # Nothing on stdout, exit 0: the edit goes ahead.
      NOTHING = Lines.new(stdout: "", stderr: "", status: 0).freeze #: Lines

      #: (Invocation) -> void
      def initialize(invocation)
        @invocation = invocation
        freeze
      end

      # The denial of an edit of a file of kind.
      #: (String) -> Lines
      def denied(kind)
        page = CarrierPracticesPage.of(kind)
        reason = Prompts.text("edit-a-carrier/read-the-page-before-the-first-edit",
                              kind:, host_guidance: page.host_guidance, check: page.check,
                              command: @invocation.in_project("show-carrier-practices", kind))
        output = { "hookSpecificOutput" => { "hookEventName" => "PreToolUse", "permissionDecision" => "deny",
                                             "permissionDecisionReason" => reason } }
        Lines.new(stdout: "#{JSON.generate(output)}\n", stderr: "", status: 0)
      end
    end
  end
end
