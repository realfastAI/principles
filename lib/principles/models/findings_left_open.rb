# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "open_finding"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Every finding the records leave open, deferred or accepted, as one fact the session-start line states: how
    # many deferred wait, and which of them has waited longest.
    class FindingsLeftOpen
      # The findings each record leaves open for the next full audit.
      #: (Array[AuditRecord]) -> FindingsLeftOpen
      def self.of(records) = new(records.flat_map(&:left_open))

      #: (Array[OpenFinding]) -> void
      def initialize(findings)
        @findings = findings
        freeze
      end

      # How many someone should raise, those deferred, how many of them have no waits_on and how many one, and the
      # first raised earliest of them as it has waited until now, or nil when none is deferred: an accepted finding
      # waits on no one by design, so every start counts the same. How long it waited runs from first_raised_at,
      # never from when its waits_on was asked, which a later audit may have given it.
      #: (Time) -> Hash[String, untyped]?
      def waiting_at(now)
        deferred = @findings.select { it.action == "deferred" }
        oldest = deferred.min_by(&:first_raised_time) or return nil

        { "count" => deferred.length, "waiting_on_no_one_named" => deferred.count(&:waiting_on_no_one_named?),
          "waiting_on_someone_named" => deferred.count(&:waiting_on_someone_named?), **oldest.waited_at(now) }
      end

      # The findings, or only the one finding_id names when it names one, as list-open-findings ID FINDING_ID lists it,
      # refused when principle_id leaves no such finding open, since an empty list would read as every one closed.
      #: (String?, String?) -> FindingsLeftOpen
      def selected(principle_id, finding_id)
        return self unless finding_id

        found = @findings.select { it.id == finding_id }
        return FindingsLeftOpen.new(found) unless found.empty?

        raise Error.new("unknown_finding",
                        "#{principle_id}'s last completed audit leaves no finding #{finding_id} open", open_ones)
      end

      # The findings, for a reader that prints more of each, such as FindingWriteUps.
      #: () -> Array[OpenFinding]
      def to_a = @findings

      # Each finding as list-open-findings --lines gives it, as it has waited until now: each principle's in id
      # order, its number read as a number, so F2 comes before F10 and an agent picking one by id finds it in place.
      #: (Time) -> Array[Hash[String, untyped]]
      def moving_at(now)
        @findings.group_by(&:principle_id).flat_map { |_, findings| findings.sort_by { in_id_order(it.id) } }
                 .map { it.moving_at(now) }
      end

      private

      # What to do instead of naming a finding that is not open: name one that is, or, with none, list every
      # principle's.
      #: () -> String
      def open_ones
        return "It leaves none open; list-open-findings without an ID lists every principle's." if @findings.empty?

        "List one of its open findings: #{@findings.map(&:id).join(", ")}"
      end

      # The sort key of a finding id: its letters, then its number as a number, then anything after.
      #: (String) -> [String, Integer, String]
      def in_id_order(id)
        letters, number, rest = id.match(/\A(\D*)(\d*)(.*)\z/m).to_a.drop(1)
        [letters.to_s, number.to_i, rest.to_s]
      end
    end
  end
end
