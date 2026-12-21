# typed: strict
# frozen_string_literal: true

require_relative "problem_lines"
require_relative "prompts"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # One carrier kind's practices page: a title, then the kind's check, the one paragraph a request prints where the
    # agent judges or edits a member of the kind, then the depth show-carrier-practices prints. The check opens the
    # page, so the two have one owner.
    class CarrierPracticesPage
      # Each kind's page, as CarrierKind names the kinds.
      PAGES = {
        "instructions" =>
          -> { Prompts.markdown("follow-each-carriers-best-practices/practices-for-instruction-files") },
        "rule" => -> { Prompts.markdown("follow-each-carriers-best-practices/practices-for-rule-files") },
        "skill" => -> { Prompts.markdown("follow-each-carriers-best-practices/practices-for-skills") },
        "subagent" => -> { Prompts.markdown("follow-each-carriers-best-practices/practices-for-subagent-definitions") },
        "hook_configuration" =>
          -> { Prompts.markdown("follow-each-carriers-best-practices/practices-for-hook-configuration") },
        "hook_script" => -> { Prompts.markdown("follow-each-carriers-best-practices/practices-for-hook-scripts") },
        "none" => -> { Prompts.markdown("follow-each-carriers-best-practices/practices-for-other-text-an-agent-reads") }
      }.freeze #: Hash[String, ^() -> String]

      PI_PAGES = {
        "pi-settings" => -> { Prompts.markdown("follow-each-carriers-best-practices/practices-for-pi-settings") },
        "pi-extension" => -> { Prompts.markdown("follow-each-carriers-best-practices/practices-for-pi-extensions") }
      }.freeze #: Hash[String, ^() -> String]

      # The page of a carrier or a Pi-specific edit practice.
      #: (String) -> CarrierPracticesPage
      def self.of(kind) = new(PAGES.fetch(kind) { PI_PAGES.fetch(kind) }.call)

      #: (String) -> void
      def initialize(markdown)
        @body = markdown.strip #: String
        freeze
      end

      # The page's Markdown.
      #: String
      attr_reader :body

      # The page as show-carrier-practices prints it, as Markdown: the page is the whole result, and an agent that
      # wants it as a document would have to decode it out of JSON.
      #: () -> Lines
      def printed = Lines.new(stdout: "#{body}\n", stderr: "", status: 0)

      # The page's opening paragraph after its title, its lines joined, as a request prints it.
      #: () -> String
      def check = body.split(/\n{2,}/).fetch(1).gsub(/\s*\n\s*/, " ")

      # The host's own guidance for the kind, to search for what an edit changes: the first of the sources its Sources
      # line lists, one a line, a plain URL where the host serves one, the page covering what the host omits (048).
      #: () -> String
      def host_guidance = body.split(/^Sources[^\n]*?: /).fetch(1).split(",\n").first.to_s.strip.delete_suffix(".")
    end
  end
end
