# typed: strict
# frozen_string_literal: true

require "json"
require_relative "../data/decoded_leaf"
require_relative "request_channel"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The bytes of a request's messages that the host added itself, by the part of the context each is: the text of
    # each string split at its reminder tags, each piece's channel told by RequestChannel, and its bytes counted as
    # JSON writes it inside the string, so the pieces of a string sum to its bytes there. Counts alone, never text.
    class CarvedMessageBytes
      # Each part carved, as [part, kind], in the order they print: a system notice's kind is resent when the same
      # text was sent earlier in the request, told from structure alone, never by reading what it says.
      CARVED = [["reminders", nil], %w[system_notices first_sent], %w[system_notices resent]]
               .freeze #: Array[[String, String?]]
      # The keys under a message's content whose strings are what it says.
      SAID = %w[text content].freeze #: Array[String]
      TAGS = Data::DecodedLeaf::TAGS
      SEGMENT_AFTER = Data::DecodedLeaf::SEGMENT_AFTER

      #: (Array[untyped]) -> void
      def initialize(messages)
        @messages = messages
        freeze
      end

      # Each part carved, as CARVED lists them, with its bytes.
      #: () -> Array[Hash[String, untyped]]
      def to_a
        totals = carved
        CARVED.map do |part, kind|
          { "part" => part, **(kind ? { "kind" => kind } : {}), "bytes" => totals[[part, kind]] }
        end
      end

      private

      # The bytes carved into each part, by [part, kind].
      #: () -> Hash[[String, String?], Integer]
      def carved
        totals = CARVED.to_h { [it, 0] }
        sent = {} #: Hash[String, bool]
        each_said do |path, role, text|
          pieces(text) do |segment, piece|
            part = part_of(RequestChannel.new(path, segment, role:).to_s, piece, sent)
            totals[part] = totals.fetch(part) + written(piece) if part
          end
        end
        totals
      end

      # Each string a message says, with its path, keys and indexes joined by dots, and its message's role.
      #: () { (String, String?, String) -> void } -> void
      def each_said(&said)
        each_string(@messages, ["messages"]) do |path, text|
          said.call(path.join("."), role_at(path), text) if said?(path)
        end
      end

      # The part a piece by channel is carved into, or nil where it stays in the conversation; a system notice's kind
      # by whether sent holds the same piece already, which it then does.
      #: (String, String, Hash[String, bool]) -> [String, String?]?
      def part_of(channel, piece, sent)
        return ["reminders", nil] if channel == "reminder"
        return unless channel == "system_message"

        resent = sent.key?(piece)
        sent[piece] = true
        ["system_notices", resent ? "resent" : "first_sent"]
      end

      # Each string in value, with its path from path, keys and indexes as strings.
      #: (untyped, Array[String]) { (Array[String], String) -> void } -> void
      def each_string(value, path, &found)
        case value
        when Hash then value.each { |key, inner| each_string(inner, [*path, key.to_s], &found) }
        when Array then value.each_with_index { |inner, index| each_string(inner, [*path, index.to_s], &found) }
        when String then found.call(path, value)
        end
      end

      # Whether the string at path is text a message says, in its content, rather than a field naming its role, a
      # block's type or an id.
      #: (Array[String]) -> bool
      def said?(path) = path[2] == "content" && (path.size == 3 || SAID.include?(path.last))

      # The role of the message path lies in, or nil for none that is a string.
      #: (Array[String]) -> String?
      def role_at(path)
        message = @messages[Integer(path.fetch(1))]
        role = message.is_a?(Hash) ? message["role"] : nil
        role.is_a?(String) ? role : nil
      end

      # Each piece of text with its segment, as DecodedLeaf splits it, each tag a reminder piece of its own.
      #: (String) { (String, String) -> void } -> void
      def pieces(text, &piece_in)
        segment = "plain"
        text.split(TAGS, -1).each do |piece|
          next piece_in.call(segment, piece) unless SEGMENT_AFTER.key?(piece)

          piece_in.call("reminder", piece)
          segment = SEGMENT_AFTER.fetch(piece)
        end
      end

      # The bytes piece takes inside a JSON string.
      #: (String) -> Integer
      def written(piece) = JSON.generate(piece).bytesize - 2
    end
  end
end
