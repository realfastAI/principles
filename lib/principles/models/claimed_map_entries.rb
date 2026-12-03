# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "principle"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The members whose role, check, name or reason fixed dispositions say they changed in the map, as each lists them
    # in changed_map_entries: replayed onto the base map to check that the map now is what they explain, and compared
    # field by field for the result.
    class ClaimedMapEntries
      # The fields of a member's entry, beside its place, that say what it is, which a fix may claim it changed.
      CLAIMED = %w[role check name reason].freeze #: Array[String]

      # Those a fix sets, as change-member-name and change-member-reason do, and never removes.
      SAID = %w[name reason].freeze #: Array[String]

      # ids are the member ids the dispositions list, once each.
      #: (Array[String]) -> void
      def initialize(ids)
        @ids = ids
        freeze
      end

      # The ids claimed.
      #: Array[String]
      attr_reader :ids

      #: () -> bool
      def empty? = @ids.empty?

      # map with each claimed member's role, check, name and reason as current holds them, refused for a member current
      # lacks, or one whose fields are as they were in map.
      #: (Principle, Principle) -> Principle
      def replayed_onto(map, current) = @ids.reduce(map) { |each, id| claimed_entry(each, current, id) }

      # Each claimed member's fields, as was in moved and now in current, where they differ.
      #: (Principle, Principle) -> Array[Hash[String, untyped]]
      def changes(moved, current) = @ids.map { |id| changed_fields(id, moved.member(id), current.member(id)) }

      private

      # The map with the claimed member's role and check as current holds them, refused when they are as
      # they were at the base commit.
      #: (Principle, Principle, String) -> Principle
      def claimed_entry(map, current, id)
        unless current.members.taken?(id)
          raise Error.new("unknown_member", "#{id} is not a member of #{current.id}",
                          "Name in changed_map_entries an id that this command lists: " \
                          "#{Error::EXECUTABLE} show-principle #{current.id}")
        end
        return replayed(map, id, current.member(id)) unless as_at_base?(map, current, id)

        raise Error.new("claimed_change_missing", "#{id}'s role, check, name and reason did not change during this " \
                                                  "audit",
                        "The role, check, name and reason of #{id} are as they were at the base commit; remove it " \
                        "from changed_map_entries.")
      end

      # The map with the member's role, name, reason and check changed to now's, as change-member-role, -name,
      # -reason, change-member-check and remove-member-check changed them; no command removes a name or reason.
      #: (Principle, String, Hash[String, untyped]) -> Principle
      def replayed(map, id, now)
        said = (SAID & now.keys).reduce(map) { |each, field| each.saying(id, field, now.fetch(field)) }
        roled = said.changing_role(id, now.fetch("role"))
        return roled.changing_check(id, now.fetch("check")) if now.key?("check")

        roled.member(id).key?("check") ? roled.removing_check(id) : roled
      end

      #: (String, Hash[String, untyped], Hash[String, untyped]) -> Hash[String, untyped]
      def changed_fields(id, was, now)
        changed = CLAIMED.reject { |field| was[field] == now[field] }
        { "member_id" => id, **changed.to_h { |field| [field, { "was" => was[field], "now" => now[field] }] } }
      end

      #: (Principle, Principle, String) -> bool
      def as_at_base?(map, current, id)
        CLAIMED.all? { |field| map.member(id)[field] == current.member(id)[field] }
      end
    end
  end
end
