# typed: strict
# frozen_string_literal: true

require_relative "problem_lines"
require_relative "prompts"
require_relative "requests_gone"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # Each session's turn openings, each with its context's bytes and the host's count of its input tokens, its
    # trend, and the files the read wrote: none; or, with --short, a line a session.
    class ContextBudgetResult
      # How many principles a --short line names by their members' bytes, the largest first.
      LARGEST = 3 #: Integer

      # Each session as plain values: its id, its trend, its last turn opening with the members it sent, the members
      # its turn openings sent all told, and, under --session, each turn opening.
      #: type session = [String?, Hash[String, untyped], Hash[String, untyped], Array[Hash[String, untyped]],
      #|                 Array[Hash[String, untyped]]?]

      # gone is what the read says of the requests removed from the log.
      #: (?gone: RequestsGone) -> void
      def initialize(gone: RequestsGone::NONE)
        @gone = gone
        freeze
      end

      # The bare command's form, bounded by sessions rather than turns, or with the session's turn openings listed.
      #: (Array[session]) -> Hash[String, untyped]
      def result(sessions)
        listed = sessions.map do |id, trend, last, members, openings|
          { "session_id" => id, "trend" => trend, "last_turn_opening" => last,
            "members_across_turn_openings" => members,
            **({ "turn_openings" => openings } if openings) }
        end
        { "status" => "context_budget_shown", "sessions" => listed, **@gone.to_h, "wrote" => [] }
      end

      # The same facts as a line a session, with a line first saying what each line holds, then one saying how many
      # requests are gone, while any is.
      #: (Array[session]) -> Lines
      def short(sessions)
        lines = [Prompts.text("read-what-reached-the-context/what-each-context-budget-line-says"), *@gone.lines,
                 *sessions.map { |id, trend, last, _, _| session_line(id, trend, last) }]
        Lines.new(stdout: lines.map { "#{it}\n" }.join, stderr: "", status: 0)
      end

      private

      #: (String?, Hash[String, untyped], Hash[String, untyped]) -> String
      def session_line(id, trend, last)
        count = trend.fetch("turn_openings")
        openings = "#{count} turn opening#{"s" unless count == 1}"
        members = "members by principle: #{by_principle(last.fetch("members"))}"
        return "#{unindexed(openings)}; one of them by part: #{by_part(last)}; #{members}" unless id

        "#{id}: #{openings}, #{trend.fetch("from")} to #{trend.fetch("to")}; " \
          "bytes #{moved(trend.fetch("bytes"))}; input tokens #{moved(trend.fetch("input_tokens"))}; " \
          "last by part: #{by_part(last)}; #{members}"
      end

      # The turn openings no index line names: with no index line they have no session, send time or response, so
      # no order or tokens. "no session" holds a space, which no session id does, so it is never taken for one.
      #: (String) -> String
      def unindexed(openings)
        "no session: #{openings} that no index line names, so with no send time, order or input tokens"
      end

      # A count's first and last, and its change, signed.
      #: (Hash[String, Integer?]) -> String
      def moved(counts)
        change = counts["change"]
        signed = change&.positive? ? "+#{change}" : shown(change)
        "#{shown(counts["first"])} -> #{shown(counts["last"])} (#{signed})"
      end

      # opening's bytes by part, a part's kinds together, in the order its parts are listed.
      #: (Hash[String, untyped]) -> String
      def by_part(opening)
        parts = opening.fetch("parts").group_by { it.fetch("part") }
        parts.map { |part, kinds| "#{part} #{kinds.sum { it.fetch("bytes") }}" }.join(", ")
      end

      # The bytes of mapped members' text sent, by principle, the largest first, and how many more.
      #: (Array[Hash[String, untyped]]) -> String
      def by_principle(members)
        totals = principle_totals(members)
        return "none" if totals.empty?

        named = totals.first(LARGEST)
        more = totals.size - named.size
        [*named.map { |principle, bytes| "#{principle} #{bytes}" }, *("#{more} more" if more.positive?)].join(", ")
      end

      # Each principle among members, with their bytes, the largest first and a tie by id.
      #: (Array[Hash[String, untyped]]) -> Array[[String, Integer]]
      def principle_totals(members)
        totals = members.group_by { it.fetch("principle") }
                        .map { |principle, parts| [principle, parts.sum { it.fetch("bytes") }] }
        totals.sort_by { |principle, bytes| [-bytes, principle] }
      end

      #: (untyped) -> String
      def shown(value) = value.nil? ? "null" : value.to_s
    end
  end
end
