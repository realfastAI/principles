# typed: strict
# frozen_string_literal: true

require "json"
require_relative "carved_message_bytes"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # A turn opening's context split into parts by bytes, each counted as the request writes it in JSON, so the parts
    # sum to its bytes: the system prompt, the tool definitions, those of the tools the host defers loading, the host's
    # reminders and system notices, and the conversation, every message so far but what the host added. It gives part
    # names and counts alone, never text.
    class ContextParts
      # The keys of a request holding its context.
      KEYS = %w[system tools messages].freeze #: Array[String]

      # body is the request as the host sent it.
      #: (Hash[String, untyped]) -> void
      def initialize(body)
        @body = body
        freeze
      end

      # Each part with its bytes, in the order a request holds them.
      #: () -> Array[Hash[String, untyped]]
      def to_a
        deferred = deferred_bytes
        carved = CarvedMessageBytes.new(Array(@body["messages"])).to_a
        conversation = written("messages") - carved.sum { it.fetch("bytes") }
        [{ "part" => "system_prompt", "bytes" => written("system") },
         { "part" => "tool_definitions", "bytes" => written("tools") - deferred },
         { "part" => "deferred_tool_definitions", "bytes" => deferred },
         *carved, { "part" => "conversation", "bytes" => conversation }]
      end

      # Every part's bytes together: the request's system prompt, tools and messages, each written as compact JSON.
      #: () -> Integer
      def bytes = KEYS.sum { written(it) }

      private

      # The bytes of the tools the host defers loading, each as JSON writes it with the comma that parts it from
      # another, while the request lists more than one tool.
      #: () -> Integer
      def deferred_bytes
        tools = @body["tools"]
        return 0 unless tools.is_a?(Array)

        deferred = tools.select { it.is_a?(Hash) && it["defer_loading"] == true }
        deferred.sum { JSON.generate(it).bytesize } + [deferred.size, tools.size - 1].min
      end

      # The bytes of the request's value at key, written as compact JSON, or none where it has none.
      #: (String) -> Integer
      def written(key) = @body.key?(key) ? JSON.generate(@body[key]).bytesize : 0
    end
  end
end
