# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The channel by which a string reached a captured request, from its JSON path, segment and the role of the
    # message it sits in, so the agent tells the host's own load from the agent reading or quoting a file. The system
    # prompt and the tool definitions are the host's; within a message, a tool's input is what the agent sent, a
    # reminder tag is the host's, wherever it sits, and a tool's result is what came back. Plain text in a message
    # whose role is system is the host's too, as its skill listing is; plain text in any other message is
    # message_text, since neither says whose it is. Printed output has no channel of its own: it arrives as a tool
    # result or a reminder.
    class RequestChannel
      # The channel each top-level key of a request names by itself.
      TOP_LEVEL = { "system" => "system", "tools" => "tool_definition" }.freeze #: Hash[String, String]
      # Every channel, in the order counts of them print: the host's own first, then what the agent sent and got back.
      NAMES = %w[system system_message tool_definition reminder tool_input tool_result message_text other]
              .freeze #: Array[String]
      # The channels by which the host itself loads text; any other is the agent reading, sending or quoting it.
      HOST = %w[system system_message tool_definition reminder].freeze #: Array[String]

      # path is the string's JSON path, its keys joined by dots, such as messages.2.content.0.content; segment is
      # reminder or plain; role is that of the message it sits in, or nil outside one.
      #: (String, String, role: String?) -> void
      def initialize(path, segment, role:)
        @keys = path.split(".").freeze #: Array[String]
        @segment = segment
        @role = role
        freeze
      end

      # Its channel's name.
      #: () -> String
      def to_s
        top = @keys.first.to_s
        return TOP_LEVEL.fetch(top) if TOP_LEVEL.key?(top)
        return "other" unless top == "messages"

        in_message
      end

      private

      # The channel of a string inside a message: what the agent sent a tool, a reminder, what a tool gave back, or
      # plain text, the host's in a system message.
      #: () -> String
      def in_message
        return "tool_input" if block_key == "input"
        return "reminder" if @segment == "reminder"
        return "tool_result" if block_key == "content"

        @role == "system" ? "system_message" : "message_text"
      end

      # The key under a message's content block, such as input, content or text, or nil for a message whose content
      # is one string.
      #: () -> String?
      def block_key = @keys[4]
    end
  end
end
