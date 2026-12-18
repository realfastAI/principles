# typed: strict
# frozen_string_literal: true

require "json"
require_relative "json_text"
require_relative "schema_check"

module Principles
  # Every file and process this tool reads or writes. data/CLAUDE.md owns the boundary.
  module Data
    # How many bytes a person lets the project's logged requests take, as its file holds it: none while there is no
    # file, and none, but unreadable, while the file does not hold one number above 0, since a limit lets requests
    # be deleted and a wrong one would delete some that the person meant to keep.
    class RequestLogSizeLimit
      #: Integer?
      attr_reader :bytes

      # The file's text for a limit of bytes.
      #: (Integer) -> String
      def self.text(bytes) = "#{JSON.pretty_generate("max_bytes" => bytes)}\n"

      # The limit text holds.
      #: (String) -> RequestLogSizeLimit
      def self.in(text)
        fields = JsonText.new(text).parsed
        bytes = fields["max_bytes"] if SchemaCheck.new("request-log-size-limit").problems(fields).empty?
        bytes&.positive? ? new(bytes) : UNREADABLE
      rescue JSON::ParserError
        UNREADABLE
      end

      #: (Integer?, ?unreadable: bool) -> void
      def initialize(bytes, unreadable: false)
        @bytes = bytes
        @unreadable = unreadable
        freeze
      end

      # Whether there is a file that sets no limit because it cannot be read as one.
      #: () -> bool
      def unreadable? = @unreadable

      NONE = new(nil) #: RequestLogSizeLimit
      UNREADABLE = new(nil, unreadable: true) #: RequestLogSizeLimit
    end
  end
end
