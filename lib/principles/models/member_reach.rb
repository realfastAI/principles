# typed: strict
# frozen_string_literal: true

require_relative "request_channel"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # How far one member's text reached the captured requests, from the places the scan saw it: how many requests
    # held its lines, and the most bytes of them one request held.
    class MemberReach
      # member is one member as the scan reports it, with its status and the places it was seen.
      #: (Hash[String, untyped]) -> void
      def initialize(member)
        @member = member
        freeze
      end

      # Its key, its id where it is now once moved, status, the requests seen holding its lines, how many of them held
      # it by each channel it came by, and its most bytes in one.
      #: () -> Hash[String, untyped]
      def to_h
        by_request = seen.group_by { it.fetch("request") }.values
        bytes = by_request.map { |places| places.sum { it.fetch("bytes") } }
        { **@member.slice("member", "id"),
          "status" => @member.fetch("status"), "seen_in" => bytes.size, "channels" => channels,
          "most_bytes" => bytes.max || 0 }
      end

      # Its reach as to_h gives it, after its principle, with the segments it was seen in, each once: bounded by the
      # member, however many requests and places hold it.
      #: () -> Hash[String, untyped]
      def listed
        { "principle" => @member.fetch("principle"), **to_h,
          "segments" => seen.map { it.fetch("segment") }.uniq }
      end

      # Whether it was seen, but in no channel the host loads by, so only where the agent read, sent or quoted it.
      #: () -> bool
      def seen_only_as_read?
        held = channels.keys
        held.any? && !held.intersect?(RequestChannel::HOST)
      end

      private

      #: () -> Array[Hash[String, untyped]]
      def seen = @member.fetch("seen")

      # How many requests held its lines by each channel, a request counted once a channel, in RequestChannel's order.
      #: () -> Hash[String, Integer]
      def channels
        requests = seen.group_by { it.fetch("channel") }
                       .transform_values { |places| places.map { it.fetch("request") }.uniq.size }
        requests.sort_by { |name, _| RequestChannel::NAMES.index(name).to_i }.to_h
      end
    end
  end
end
