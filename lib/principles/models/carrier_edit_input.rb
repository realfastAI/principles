# typed: strict
# frozen_string_literal: true

require "json"
require_relative "carrier_kind"
require_relative "project"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The JSON a PreToolUse hook on Edit and Write is given on stdin, as far as report-before-carrier-edit reads it:
    # the session and the carrier kind of the file the call would edit, inside the project. Input that is not JSON,
    # names a session that is no plain name, or a file outside the project, gives no kind, since a hook reports what
    # it can rather than refuse.
    class CarrierEditInput
      # A session id safe to name a folder by.
      PLAIN = /\A[A-Za-z0-9_-]+\z/ #: Regexp

      # The session the call is in, or nil.
      #: String?
      attr_reader :session

      # text is the hook's input; project is the session's project, which places the file the call names.
      #: (String, Project) -> void
      def initialize(text, project)
        given = parsed(text)
        given = {} unless given.is_a?(Hash)
        session = given["session_id"]
        @session = session.is_a?(String) && PLAIN.match?(session) ? session : nil #: String?
        tool_input = given["tool_input"]
        file = tool_input["file_path"] if tool_input.is_a?(Hash)
        @path = file.is_a?(String) ? project.harness.path_in_project(file) : nil #: String?
        freeze
      end

      # The carrier kind of the file the call would edit, or nil when there is no session, no file in the project,
      # or no kind a host loads by itself.
      #: () -> String?
      def kind
        return nil unless @session && @path

        name = CarrierKind.new(@path).name
        name == CarrierKind::NONE ? nil : name
      end

      private

      #: (String) -> untyped
      def parsed(text)
        JSON.parse(text)
      rescue JSON::ParserError
        nil
      end
    end
  end
end
