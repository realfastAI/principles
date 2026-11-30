# typed: strict
# frozen_string_literal: true

require_relative "../data/request_shape"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Whether a model turn's request opens a turn of the agent's or continues one after a tool result; only a model
    # turn has one. The host does not say; this is a heuristic from how the request's last message ends: user or
    # system text with no tool result opens a turn, and a tool result continues one. Text the host adds mid-turn
    # with no tool result would read as opening one. A request ending any other way is unclassified.
    class TurnPosition
      # Every position, in the order counts of them print.
      NAMES = %w[turn_opening mid_turn unclassified].freeze #: Array[String]
      # The position each ending the scan reads names.
      BY_ENDING = { "text" => "turn_opening", "tool_result" => "mid_turn" }.freeze #: Hash[String, String]

      # How many of requests, as RequestKind labels them, are at each position, every position counted.
      #: (Array[Hash[String, String?]]) -> Hash[String, Integer]
      def self.counted(requests) = NAMES.to_h { |name| [name, requests.count { it["turn_position"] == name }] }

      # How many of each query_source's model turns, as RequestKind labels them, are at each position, every
      # position counted, by query_source in name order; a request the index gives no query_source is under orphan.
      #: (Array[Hash[String, String?]]) -> Hash[String, Hash[String, Integer]]
      def self.counted_by_query_source(requests)
        turns = requests.select { it["turn_position"] }.group_by { it["query_source"] || "orphan" }
        turns.sort.to_h { |source, those| [source, counted(those)] }
      end

      # shape is the model turn's request's, as Data::RequestShape gives it.
      #: (Data::RequestShape) -> void
      def initialize(shape)
        @shape = shape
        freeze
      end

      # Its position's name.
      #: () -> String
      def to_s = @shape.continues_thread? ? "mid_turn" : BY_ENDING.fetch(@shape.ending, "unclassified")
    end
  end
end
