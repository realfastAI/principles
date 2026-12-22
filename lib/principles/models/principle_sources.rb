# typed: strict
# frozen_string_literal: true

require_relative "principle"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The packages a principle was ported from, by package id, as its map keeps them: whose each is, the members each
    # of its kinds of place was put in, and what the port left out and did not cover.
    class PrincipleSources
      #: (Principle) -> void
      def initialize(principle)
        @principle = principle
        @entries = principle.to_h.fetch("sources", {}) #: Hash[String, untyped]
        freeze
      end

      # The principle with entry as what its map says of package_id, in place of any it had.
      #: (String, Hash[String, untyped]) -> Principle
      def recording(package_id, entry)
        Principle.new(@principle.id, @principle.to_h.merge("sources" => @entries.merge(package_id => entry)))
      end

      # The entry of each package as printed, by the package's id.
      #: () -> Hash[String, Hash[String, untyped]]
      def to_h = @entries.to_h { |package_id, _| [package_id, shown(package_id)] }

      # The entry of package_id as printed: each member it was placed in by its id now, not the key the map keeps, and
      # apart from them the key of each one the map no longer holds.
      #: (String) -> Hash[String, untyped]
      def shown(package_id)
        entry = @entries.fetch(package_id)
        placed = entry.fetch("placed")
        gone = placed.transform_values { |keys| keys.reject { member(it) } }.reject { |_, keys| keys.empty? }
        entry.merge("placed" => placed.transform_values { |keys| keys.filter_map { member(it)&.id } },
                    **(gone.empty? ? {} : { "no_longer_mapped" => gone }))
      end

      # Each package whose port left a kind of place out or did not cover a path, with both.
      #: () -> Array[Hash[String, untyped]]
      def left_out
        @entries.map { |package_id, entry| { "package" => package_id, **entry.slice("left_out", "not_covered") } }
                .reject { it.fetch("left_out").empty? && it.fetch("not_covered").empty? }
      end

      private

      #: (String) -> Member?
      def member(key) = @principle.members.with_key(key)
    end
  end
end
