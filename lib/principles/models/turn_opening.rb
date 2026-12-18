# typed: strict
# frozen_string_literal: true

require_relative "../data/logged_request_scan"
require_relative "context_parts"
require_relative "dropped_thinking"
require_relative "members_by_part"
require_relative "part_token_estimates"
require_relative "request_time"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # A captured request that opens one of the agent's turns, whose body is the whole context the host loaded before
    # the turn's work started, and the host's own count of the tokens it took. A request continuing a thread sends
    # only what it adds, so only a turn opening's body is its context (034, F7). It gives counts alone, never text.
    class TurnOpening
      # The usage fields that together count every input token the request took, cached or not.
      INPUT_TOKENS = %w[input_tokens cache_read_input_tokens cache_creation_input_tokens].freeze #: Array[String]

      # The turn openings among scan's requests, as RequestKind labels them, grouped by session in the order their
      # first was sent, each session's in the order they were sent, leaving out one whose request was deleted meanwhile.
      # members gives, by request file, the mapped members each sent.
      #: (Array[Hash[String, String?]], Data::LoggedRequestScan, ?Hash[String, MembersByPart])
      #|   -> Array[[String?, Array[TurnOpening]]]
      def self.by_session(requests, scan, members = {})
        openings = requests.select { it["turn_position"] == "turn_opening" }.filter_map do |request|
          file = request.fetch("file").to_s
          body = scan.body(file) or next
          new(request, body, scan, members.fetch(file) { MembersByPart.new([]) })
        end
        openings.sort_by { RequestTime.new(it.request_at) }.group_by(&:session_id).to_a
      end

      # request is its row as the scan lists it, and sent its body; its response is read from scan; members are the
      # mapped members it sent.
      #: (Hash[String, String?], untyped, Data::LoggedRequestScan, MembersByPart) -> void
      def initialize(request, sent, scan, members)
        @request = request
        @members = members
        response = request["response_file"]
        @response = response && scan.response(response) #: untyped
        @body = DroppedThinking.new(@response).from(sent) #: untyped
        @dropped_bytes = ContextParts.new(sent).bytes - parts.bytes #: Integer
        freeze
      end

      #: () -> String?
      def session_id = @request["session_id"]

      # When it was sent, in UTC, from its index line.
      #: () -> String?
      def request_at = RequestTime.new(@request["timestamp"]).utc

      # Its context's parts, as ContextParts splits them, without the thinking blocks its response says the server
      # dropped; any other key of the request, such as its metadata, is not context.
      #: () -> ContextParts
      def parts = ContextParts.new(@body)

      # Every input token its response counted, cached or not.
      #: () -> Integer?
      def input_tokens
        usage = @response.is_a?(Hash) ? @response["usage"] : nil
        INPUT_TOKENS.sum { usage.fetch(it, 0) } if usage.is_a?(Hash)
      end

      # The mapped members it sent, by principle and part.
      #: MembersByPart
      attr_reader :members

      # Its counts, with the members it sent, as --session lists each turn opening.
      #: () -> Hash[String, untyped]
      def with_members = to_h.merge("members" => @members.to_a)

      #: () -> Hash[String, untyped]
      def to_h
        split = parts
        estimates = PartTokenEstimates.new(split.to_a, input_tokens)
        { "request" => @request.fetch("file"), "request_at" => request_at, "bytes" => split.bytes,
          "dropped_bytes" => @dropped_bytes, "input_tokens" => input_tokens,
          "bytes_per_token" => estimates.bytes_per_token, "parts" => estimates.to_a }
      end
    end
  end
end
