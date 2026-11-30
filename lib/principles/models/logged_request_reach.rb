# typed: strict
# frozen_string_literal: true

require_relative "member_reach"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # How far each member's text reached, compactly, from where the scan of the captured requests saw it: how many of
    # the scanned requests held its lines, and the most bytes of them one request held. A full audit's request prints
    # it, so the agent judging a member weighs whether it reaches the agent and what it costs there.
    class LoggedRequestReach
      # members is each member as the scan reports it, with its status and the places it was seen; scanned is how many
      # requests the scan read whole, and unreadable how many it could not, since what they held is unknown; carried
      # names each member a full audit carries forward, which is listed too, marked, since one that never loads still
      # fails its principle; model_turns counts the model turns at each turn position, in all and by query_source,
      # by the name each prints under.
      #: (Array[Hash[String, untyped]], scanned: Integer,
      #|  model_turns: { model_turns_by_position: Hash[String, Integer],
      #|                 model_turns_by_query_source: Hash[String, Hash[String, Integer]] },
      #|  ?unreadable: Integer, ?carried: Array[String]) -> void
      def initialize(members, scanned:, model_turns:, unreadable: 0, carried: [])
        @members = members
        @carried = carried
        @model_turns = model_turns
        @scanned = scanned
        @unreadable = unreadable
        freeze
      end

      # The requests scanned, any it could not read, the model turns by turn position, each member's status, the
      # requests seen holding its lines and its most bytes in one, and whether the audit carries it forward, and, while
      # any is, the key of each member seen only where the agent read, sent or quoted it.
      #: () -> Hash[String, untyped]
      def to_h
        reaches = @members.map { [it.fetch("member"), MemberReach.new(it)] }
        read = reaches.select { |_, reach| reach.seen_only_as_read? }.map(&:first)
        { "requests" => @scanned, **({ "unreadable" => @unreadable } if @unreadable.positive?),
          **@model_turns.transform_keys(&:to_s), "members" => reaches.map { |key, reach| shown(key, reach) },
          **({ "seen_only_as_read" => read } unless read.empty?) }
      end

      private

      # The reach of the member keyed key, marked when the audit carries it forward.
      #: (String, MemberReach) -> Hash[String, untyped]
      def shown(key, reach)
        @carried.include?(key) ? reach.to_h.merge("carried_forward" => true) : reach.to_h
      end
    end
  end
end
