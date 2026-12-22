# typed: strict
# frozen_string_literal: true

require_relative "member_loads"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The bytes the members a package's kinds were placed in hold in files every session loads, beside what a kind costs
    # its publisher where its package says: facts for the agent to weigh, with no verdict. A map cannot tell what the
    # port added from what was there before, so a member's whole text counts.
    class PlacedBytes
      # placed gives each kind's members by id, costs each kind's bytes for its publisher where its package says, and
      # loads when each member's file loads, by the member's id.
      #: (Hash[String, Array[String]], costs: Hash[String, Integer], loads: Hash[String, MemberLoads]) -> void
      def initialize(placed, costs:, loads:)
        @placed = placed
        @costs = costs
        @loads = loads
        freeze
      end

      # A row for each kind placed whose members hold such bytes, or may, and for each whose package says its cost.
      # Only a member's own lines count, and only where its file loads at every session's start; one whose loading or
      # text this tool cannot tell is named, not counted.
      #: () -> Array[Hash[String, untyped]]
      def to_a = @placed.filter_map { |kind, ids| row(kind, ids) }

      private

      # Nil for a kind with no cost given, whose members all load later.
      #: (String, Array[String]) -> Hash[String, untyped]?
      def row(kind, ids)
        bytes = ids.to_h { [it, every_session(@loads.fetch(it))] }
        not_counted = bytes.select { |_, size| size.nil? }.keys
        placed = bytes.values.compact.sum
        return unless @costs.key?(kind) || placed.positive? || not_counted.any?

        { "kind" => kind, "placed_bytes" => placed, "publisher_bytes" => @costs[kind],
          "not_counted" => (not_counted if not_counted.any?) }.compact
      end

      # The bytes a member's text holds in a file every session loads, none where its file loads later; nil when that
      # cannot be told.
      #: (MemberLoads) -> Integer?
      def every_session(loads)
        return unless loads.determined?

        loads.at_session_start? ? loads.member_size["member_bytes"] : 0
      end
    end
  end
end
