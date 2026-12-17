# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../views/transcript_reading_result"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # The switch the person's answer sets: whether this tool may read the project's Claude Code transcripts, kept
    # as a marker in the repository's common git folder, which list-recurring-costs reads (047).
    class TranscriptReadingSwitch < Command
      #: (String, String?, Hash[String, untyped]) -> untyped
      def call(command, _id, _options)
        naming_the_executable do
          reading = @project.transcript_reading
          result = Views::TranscriptReadingResult.new(invocation)
          case command
          when "turn-on-transcript-reading" then turned_on(reading, result)
          when "turn-off-transcript-reading" then result.turned_off(removed: reading.turn_off)
          else unknown(command)
          end
        end
      end

      private

      # Turns the reading on, offering the hook entry that points to the costs where a hand-wired project lacks it.
      #: (Models::TranscriptReading, Views::TranscriptReadingResult) -> Hash[String, untyped]
      def turned_on(reading, result)
        lacking = @project.harness.wired_without_recurring_costs?(@tool.runs_from)
        result.turned_on(wrote: reading.turn_on, wired_without_recurring_costs: lacking)
      end
    end
  end
end
