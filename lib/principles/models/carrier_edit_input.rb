# typed: strict
# frozen_string_literal: true

require "json"
require_relative "carrier_kind"
require_relative "project"
require_relative "shell_command_writes"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The JSON a PreToolUse hook on Edit, Write and Bash is given on stdin, as far as report-before-carrier-edit reads
    # it: the session and the carrier kinds of the files the call would edit inside the project, the one an edit
    # names or those a shell command names as ones it writes. Input that is not JSON, names a session that is no plain
    # name, or files outside the project, gives no kind, since a hook reports what it can rather than refuse.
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
        tool_input = {} unless tool_input.is_a?(Hash)
        @paths = named(tool_input, given["cwd"]).filter_map { project.harness.path_in_project(it) } #: Array[String]
        freeze
      end

      # The carrier kinds of the files the call would edit, in the order it names them, each once: none when there
      # is no session, no file in the project, or no kind a host loads by itself.
      #: () -> Array[String]
      def kinds
        return [] unless @session

        @paths.map { CarrierKind.new(it).name }.uniq - [CarrierKind::NONE]
      end

      private

      # The full paths the call names: an edit's file, or the files a shell command writes, placed by its folder.
      #: (Hash[untyped, untyped], untyped) -> Array[String]
      def named(tool_input, cwd)
        file = tool_input["file_path"]
        return [file] if file.is_a?(String)

        command = tool_input["command"]
        return [] unless command.is_a?(String) && cwd.is_a?(String)

        ShellCommandWrites.new(command).paths.map { it.start_with?("/") ? it : "#{cwd}/#{it}" }
      end

      #: (String) -> untyped
      def parsed(text)
        JSON.parse(text)
      rescue JSON::ParserError
        nil
      end
    end
  end
end
