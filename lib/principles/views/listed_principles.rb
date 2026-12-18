# typed: strict
# frozen_string_literal: true

require_relative "invocation"
require_relative "../prose_list"
require_relative "records_waiting_on_an_upgrade"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # list-principles' result: each mapped principle, then what to run next, which offers only commands this copy can
    # run on one of them, and ends with what waits on an upgrade and how to update once.
    class ListedPrinciples
      # Each entry is { "id", "description", "members_by_freshness" }, or an id with the refusal of its map, and with a
      # state when a later copy wrote that map. waiting is each principle whose audits wait on an upgrade; update says
      # how to update so this copy can read the maps, or is nil when it can.
      #: (Invocation, Array[Hash[String, untyped]], waiting: RecordsWaitingOnAnUpgrade, update: String?) -> void
      def initialize(invocation, entries, waiting:, update:)
        @invocation = invocation
        @entries = entries
        @waiting = waiting
        @update = update
        freeze
      end

      # A map a later copy wrote is listed by its state alone, since next_action says once how to update.
      #: () -> Hash[String, untyped]
      def to_h
        { "principles" => @entries.map { it.key?("state") ? it.except("refusal") : it },
          "next_action" => next_action.join("\n") }
      end

      private

      #: () -> Array[String]
      def next_action
        survey = @invocation.in_project("list-candidate-files")
        return ["To map one, start with: #{survey}"] if @entries.empty?

        changed = @invocation.in_project("list-candidate-files", usage: "--commits-after REV")
        [*show_or_audit, "To survey this project: #{survey}",
         "To survey the principles a change carries: #{changed}", *waits]
      end

      # Showing a principle while this copy can read one, and auditing one while it can also write one's record. A map
      # listed with its refusal alone counts, since repairing it leaves it to show and audit.
      #: () -> Array[String]
      def show_or_audit
        readable = @entries.reject { it.key?("state") }.map { it.fetch("id") }
        show = "To see a principle's members, a line each (each whole without --lines): " \
               "#{@invocation.in_project("show-principle", usage: "ID --lines")}"
        audit = "To audit it: #{@invocation.in_project("start-audit", usage: "ID --as read-to-judge")}"
        ids = "To list only their ids, a line each: #{@invocation.in_project("list-principles", usage: "--lines")}"
        [(show if readable.any?), ids, (audit if (readable - @waiting.principles).any?)].compact
      end

      # The principles whose audits wait on an upgrade, then how to update, which the maps' own update says where a map
      # waits too.
      #: () -> Array[String]
      def waits
        return [@update].compact if @waiting.empty?

        held = "The audits of #{ProseList.new(@waiting.principles)} wait on an upgrade."
        @update ? [held, @update] : ["#{held} #{@waiting.update}"]
      end
    end
  end
end
