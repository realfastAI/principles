# typed: strict
# frozen_string_literal: true

require_relative "../data/logged_request_scan"
require_relative "../data/request_shape"
require_relative "turn_position"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Whether a captured request was a model turn of a thread or a side call made on its behalf, such as a summary
    # or a permission check, which the host sends under the same query_source. The host does not say. A request
    # continuing a thread is a model turn. Any other request under one of the host's side-call sources is a side call,
    # since it can carry the thread's whole context and tools. Any other request still is told by a heuristic from its
    # shape alone: a model turn lists tools, and a side call lists none and holds one or two messages. A request that
    # is neither is unclassified rather than guessed at.
    class RequestKind
      # Every kind, in the order counts of them print.
      NAMES = %w[model_turn side_call unclassified].freeze #: Array[String]
      # The most messages a side call holds.
      SIDE_CALL_MESSAGES = 2
      # The query_sources whose requests that continue no thread are the host's side calls, a label-based exception to
      # the shape rule from one log: on 2026-11-28 this project's held 21, 10, 9 and 1 of them, each with tools, none
      # in a thread and none continued. sdk is left out, since a headless run's own model turns go under it.
      SIDE_CALL_SOURCES = %w[away_summary compact prompt_suggestion web_search_tool].freeze #: Array[String]

      # Each of scan's requests with its kind, from its shape, and a model turn with its
      # TurnPosition too; one the scan read no shape of, as it could not read it through, is left without.
      #: (Data::LoggedRequestScan) -> Array[Hash[String, String?]]
      def self.labelled(scan)
        shapes = scan.request_shapes
        scan.requests.map do |request|
          shape = shapes[request.fetch("file").to_s]
          next request unless shape

          kind = new(shape, query_source: request["query_source"]).to_s
          next request.merge("kind" => kind) unless kind == "model_turn"

          request.merge("kind" => kind, "turn_position" => TurnPosition.new(shape).to_s)
        end
      end

      # shape is the request's, as Data::RequestShape gives it, and query_source the one its index line gives, if any.
      #: (Data::RequestShape, ?query_source: String?) -> void
      def initialize(shape, query_source: nil)
        @shape = shape
        @query_source = query_source
        freeze
      end

      # Its kind's name.
      #: () -> String
      def to_s
        return "model_turn" if @shape.continues_thread?
        return "side_call" if SIDE_CALL_SOURCES.include?(@query_source)
        return "model_turn" if @shape.tools.positive?

        (1..SIDE_CALL_MESSAGES).cover?(@shape.messages) ? "side_call" : "unclassified"
      end
    end
  end
end
