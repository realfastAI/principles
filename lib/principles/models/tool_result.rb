# typed: strict
# frozen_string_literal: true

require_relative "tool_call"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # One tool result coming back to the agent, as its transcript records it: the call it answers, whether it was an
    # error, and its text, which this tool reads only to tell the error's class and never prints.
    class ToolResult
      # Each specific class of tool error, by the shape of the error text that tells it, the first match winning.
      SPECIFIC = [
        [/classifier gave no verdict/i, "host classifier gave no verdict"],
        [/operation not permitted/i, "sandbox refused a write"],
        [/CONFLICT/, "merge conflict"],
        [/No task found/, "task id not found"],
        [/InputValidationError/, "tool input invalid"],
        [/has not been read|been modified since/, "edit before read or after a change"],
        [/String to replace not found|Found \d+ matches/, "edit string not found or not unique"],
        [/Blocked:.*sleep|sleep.*blocked/i, "sleep then read blocked"],
        [/\Ausage:|Exit code \d+\s+usage:/i, "usage error"],
        [/\AExit code \d+/, "command exited non-zero"]
      ].freeze #: Array[[Regexp, String]]

      # What a principles hook's stop opens with: the hook's event and tool, then its name (047 R5).
      HOOK_STOP = /\A\w+:\w+ hook error: principles:/ #: Regexp

      # What the host's refusal of a call opens with: its permission settings working, the person's to change.
      HOST_REFUSAL = /\APermission for this (?:\w+ ){1,2}(?:was|has been) denied/ #: Regexp

      # What the person's refusal of a call opens with.
      PERSON_REFUSAL = /\AThe user doesn't want to (?:take this action|proceed with this tool use)/ #: Regexp

      # What the host's hold of a call opens with, in the host's own wrapping: it delivered a message first, and asks
      # for the call again if it still fits.
      HOST_HOLD = /\A(?:<tool_use_error>)?This call has not run, because a message for you came first/ #: Regexp

      # A line printing a principles refusal, as Error and FailureRefusal write it: its status, then its code.
      PRINCIPLES_REFUSAL = /^\{"status":"(?:refused|usage_error)","code":"([a-z_]+)"/ #: Regexp

      # What the shape of a principles refusal opens with, its code following.
      REFUSED = "principles refused, code " #: String

      #: String
      attr_reader :call_id
      #: Time
      attr_reader :at

      # Each tool result in a user record's content.
      #: (Array[untyped], Time) -> Array[ToolResult]
      def self.in(content, at)
        content.filter_map do |part|
          next unless part.is_a?(Hash) && part["type"] == "tool_result"

          new(call_id: part["tool_use_id"].to_s, error: part["is_error"] == true, text: text_of(part["content"]), at:)
        end
      end

      # A result's content as one text: a string, or the text of each of its parts.
      #: (untyped) -> String
      def self.text_of(content)
        return content.to_s unless content.is_a?(Array)

        content.filter_map { it["text"] if it.is_a?(Hash) }.join(" ")
      end

      #: (call_id: String, error: bool, text: String, at: Time) -> void
      def initialize(call_id:, error:, text:, at:)
        @call_id = call_id
        @error = error
        @text = text
        @at = at
        freeze
      end

      #: () -> bool
      def error? = @error

      # Whether a principles hook stopped the call, by design, expecting it made again once its ask is done.
      #: () -> bool
      def hook_stop? = @error && HOOK_STOP.match?(@text)

      # Whether the person refused the call: they corrected the agent.
      #: () -> bool
      def refused_by_person? = @error && PERSON_REFUSAL.match?(@text)

      # The shape of the cost this result of call shows, as a row names it: a principles refusal by its code, or a
      # tool error by its class; nil when it shows none.
      #: (ToolCall) -> String?
      def cost(call)
        code = @text[PRINCIPLES_REFUSAL, 1] if @error && call.principles?
        return "#{REFUSED}#{code}" if code

        error = error_class(call)
        "tool error, #{error}" if error
      end

      # The class of this error of call, "other" when it matches none, or nil for a result that is not an error or
      # that is a designed flow: a principles hook's stop, a refusal by the host or the person, the host's hold to
      # deliver a message, or an exit that answers (047 R5).
      #: (ToolCall) -> String?
      def error_class(call)
        return if !@error || designed?(call)

        SPECIFIC.find { |shape, _| shape.match?(@text) }&.last || "other"
      end

      private

      #: (ToolCall) -> bool
      def designed?(call)
        code = @text[/\AExit code (\d+)/, 1]
        return true if hook_stop? || refused_by_person? || HOST_REFUSAL.match?(@text) || HOST_HOLD.match?(@text)

        !code.nil? && call.answering_exit?(code.to_i)
      end
    end
  end
end
