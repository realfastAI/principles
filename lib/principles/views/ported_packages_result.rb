# typed: strict
# frozen_string_literal: true

require_relative "prompts"
require_relative "request_part"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # How a full audit's request lists what the ports of this principle left out and did not cover, whose reasons the
    # project may have outgrown.
    class PortedPackagesResult
      # The part this lists, by the name the request prints it under and start-audit --part takes.
      PART = "ported_packages" #: String

      # packages are each port that left something out, its package with the kinds left out and the paths not covered.
      #: (Array[Hash[String, untyped]]) -> void
      def initialize(packages)
        @packages = packages
        freeze
      end

      # The request's part listing them, with what to judge of each; nil when no port left anything out. It adds nothing
      # to the template: a reason that no longer holds is a finding like any other.
      #: () -> RequestPart?
      def part
        return if @packages.empty?

        text = Prompts.text("assess-every-member/judge-whether-what-a-port-left-out-still-holds")
        RequestPart.new(shown: { PART => @packages }, slots: {},
                        instructions: [Instruction.of_paragraphs("#{PART}_instruction", text) { true }])
      end
    end
  end
end
