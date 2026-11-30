# typed: strict
# frozen_string_literal: true

module Principles
  # Every file and process this tool reads or writes. data/CLAUDE.md owns the boundary.
  module Data
    # A captured request's shape, as the scan reads it: how many tools it lists, how many messages it holds, how its
    # last message ends, text, tool_result or other, and its thread role, continues when it names the message before
    # it in the host's server-side thread, starts when its thread names none, and none without one: each a fixed
    # word, never the request's own text. A plain class, not ::Data.define, since Sorbet's strict level needs a
    # signature for each reader.
    class RequestShape
      #: (tools: Integer, messages: Integer, ending: String, ?thread: String) -> void
      def initialize(tools:, messages:, ending:, thread: "none")
        @tools = tools
        @messages = messages
        @ending = ending
        @thread = thread
        freeze
      end

      #: Integer
      attr_reader :tools, :messages

      #: String
      attr_reader :ending, :thread

      # Whether the request continues a thread, sending only what it adds to the one before.
      #: () -> bool
      def continues_thread? = @thread == "continues"
    end
  end
end
