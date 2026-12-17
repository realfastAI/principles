# typed: strict
# frozen_string_literal: true

require_relative "prompts"

module Principles
  module Views
    # Root entry predictions kept separate from the survey's selected files.
    class RootEntries
      #: (Hash[String, untyped], precedence: Array[String], claude_exists: bool) -> void
      def initialize(pi_entry, precedence:, claude_exists:)
        @pi_entry = pi_entry
        @precedence = precedence
        @claude_exists = claude_exists
        freeze
      end

      #: () -> Hash[String, untyped]
      def to_h
        { "pi" => @pi_entry.merge("why" => "First usable of #{@precedence.join(", ")}.",
                                  "basis" => "Pi 1.7.0; trusted project-root launch; project-local prediction"),
          "claude_code" => { "path" => "CLAUDE.md", "exists" => @claude_exists,
                             "why" => "Conventional project root instructions, if present." } }
      end

      # show-root-entries' next step: read Pi's root file and judge its handoff, or hear that Pi reads none yet or
      # that which it reads is not settled, and that Claude Code reads no root entry yet when its CLAUDE.md is missing.
      #: () -> String
      def next_action
        claude = Prompts.text("place-shared-guidance/claude-code-reads-no-root-entry-yet") unless @claude_exists
        [pi_step, claude].compact.join(" ")
      end

      #: () -> String
      def question = Prompts.text("find-a-principle-to-map/place-shared-guidance-from-root-entries")

      private

      # Pi's part of the next step, by the status of its root file.
      #: () -> String
      def pi_step
        path = @pi_entry["path"].to_s
        case @pi_entry.fetch("status")
        when "selected" then Prompts.text("place-shared-guidance/read-the-pi-entry-and-judge-its-handoff", path:)
        when "absent" then Prompts.text("place-shared-guidance/pi-reads-no-root-file-yet")
        else Prompts.text("place-shared-guidance/pi-root-file-not-settled", path:)
        end
      end
    end
  end
end
