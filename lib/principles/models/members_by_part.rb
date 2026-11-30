# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The bytes of mapped members' text one request sent, by principle and by the part of its context each was sent
    # in, from where MembersInLoggedRequests saw them. Each occurrence costs its bytes, so a member sent twice counts
    # twice in bytes and once among the members. It gives principle ids and counts alone, never text (034).
    class MembersByPart
      # The part of a request's context each host channel sends; any other channel is the conversation's.
      PARTS = { "system" => "system_prompt", "tool_definition" => "tool_definitions", "reminder" => "reminders",
                "system_message" => "system_notices" }.freeze #: Hash[String, String]
      # The parts in the order ContextParts lists them.
      ORDER = %w[system_prompt tool_definitions deferred_tool_definitions reminders system_notices
                 conversation].freeze #: Array[String]

      # Each request's members by part, by request file, from members as MembersInLoggedRequests reports them, each
      # with the places it was seen, and deferred, each tool a request defers loading as [request, path].
      #: (Array[Hash[String, untyped]], ?Array[[String, String]]) -> Hash[String, MembersByPart]
      def self.by_request(members, deferred = [])
        places = members.flat_map { |member| member.fetch("seen").map { [member, it] } }
        places.group_by { |_, place| place.fetch("request").to_s }.to_h do |request, held|
          tools = deferred.filter_map { |at, path| path if at == request }
          [request, new(held.map { |member, place| sent(member, place, tools) })]
        end
      end

      # Several requests' members by part together, as a session's turn openings sent them.
      #: (Array[MembersByPart]) -> MembersByPart
      def self.together(each) = new(each.flat_map(&:held))

      # Where member was seen at place, as [principle, member, part, bytes]: a tool among deferred, the paths of
      # those the request defers loading, is its own part.
      #: (Hash[String, untyped], Hash[String, untyped], Array[String]) -> [String, String, String, Integer]
      def self.sent(member, place, deferred)
        path = place.fetch("path").to_s
        part = if deferred.any? { path == it || path.start_with?("#{it}.") } then "deferred_tool_definitions"
               else PARTS.fetch(place.fetch("channel"), "conversation")
               end
        [member.fetch("principle"), member.fetch("member"), part, place.fetch("bytes")]
      end

      # held is each place a member was seen, as [principle, member, part, bytes].
      #: (Array[[String, String, String, Integer]]) -> void
      def initialize(held)
        @held = held
        freeze
      end

      #: Array[[String, String, String, Integer]]
      attr_reader :held

      # Each principle's members seen in each part, how many distinct members and the bytes of every occurrence, by
      # principle and in the parts' order.
      #: () -> Array[Hash[String, untyped]]
      def to_a
        @held.group_by { |principle, _, part| [principle, part] }
             .sort_by { |(principle, part), _| [principle, ORDER.index(part) || ORDER.size] }
             .map do |(principle, part), seen|
               { "principle" => principle, "part" => part, "members" => seen.map { it[1] }.uniq.size,
                 "bytes" => seen.sum(&:last) }
             end
      end
    end
  end
end
