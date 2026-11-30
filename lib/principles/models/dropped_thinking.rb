# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The thinking blocks a response says the server dropped from its request, each by its path in the request, such
    # as messages.10.content.0. A dropped block costs no tokens, so a request's context is measured without them.
    class DroppedThinking
      # response is the response as the host logged it, or nil for none.
      #: (untyped) -> void
      def initialize(response)
        # Deepest and latest first, so leaving one out moves no index another names.
        @paths = listed(response).map { it.split(".") }.sort_by { |keys| keys.map { sortable(it) } }
                                 .reverse.freeze #: Array[Array[String]]
        freeze
      end

      # body without each dropped block, body itself left as it was; a path naming nothing in it is passed over.
      #: (untyped) -> untyped
      def from(body) = @paths.reduce(body) { |kept, keys| without(kept, keys) }

      private

      # The path of each block response says was dropped.
      #: (untyped) -> Array[String]
      def listed(response)
        transformations = response.is_a?(Hash) ? Array(response["input_transformations"]) : []
        transformations.filter_map { it["path"] if it.is_a?(Hash) && it["type"] == "thinking_dropped" }.grep(String)
      end

      # A key as it sorts beside its siblings: an index by its number, before any name.
      #: (String) -> [Integer, Integer, String]
      def sortable(key)
        index = index_of(key)
        index ? [0, index, ""] : [1, 0, key]
      end

      # The array index key names, or nil for a key that is no index.
      #: (String?) -> Integer?
      def index_of(key) = key&.match?(/\A\d+\z/) ? key.to_i : nil

      # value without what keys name in it, copied only along the way there; value itself where keys name nothing.
      #: (untyped, Array[String]) -> untyped
      def without(value, keys)
        key, *rest = keys
        case value
        when Array then without_at(value, index_of(key), rest)
        when Hash then without_key(value, key.to_s, rest)
        else value
        end
      end

      # hash without key, or without what rest names under it; hash itself where it has no key.
      #: (Hash[untyped, untyped], String, Array[String]) -> Hash[untyped, untyped]
      def without_key(hash, key, rest)
        return hash unless hash.key?(key)

        rest.empty? ? hash.except(key) : hash.merge(key => without(hash[key], rest))
      end

      # list without the element at index, or without what rest names inside it; list itself where index is none.
      #: (Array[untyped], Integer?, Array[String]) -> Array[untyped]
      def without_at(list, index, rest)
        return list unless index && index < list.size

        copy = list.dup
        rest.empty? ? copy.delete_at(index) : copy[index] = without(list[index], rest)
        copy
      end
    end
  end
end
