# typed: strict
# frozen_string_literal: true

require "json"
require_relative "../data/source_checkout"
require_relative "carrier_kind"
require_relative "carrier_pages_shown"
require_relative "project"
require_relative "shell_command_writes"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The JSON a PreToolUse hook on Edit, Write and Bash is given on stdin, as far as report-before-carrier-edit reads
    # it: the context the call is in, a session's main thread or one of its subagents, and the carrier kinds of the
    # files the call would edit inside the project, the one an edit names or those a shell command names as ones it
    # writes. Input that is not JSON, names a session that is no plain name, or files outside the project, gives no
    # kind, since a hook reports what it can rather than refuse.
    class CarrierEditInput
      # The context the call is in, as a folder name, or nil when it names no session: the session's id for its main
      # thread, or that and the subagent's agent_id, joined by a dot, which no plain id holds, since a subagent's
      # context starts without the pages its session read.
      #: String?
      attr_reader :context

      # text is the hook's input; project is the session's project, which places the file the call names.
      #: (String, Project, ?running_in_pi: bool) -> void
      def initialize(text, project, running_in_pi: false)
        @project = project
        @running_in_pi = running_in_pi
        given = parsed(text)
        given = {} unless given.is_a?(Hash)
        @context = context_of(given) #: String?
        @cwd = full_path(given["cwd"]) #: String?
        tool_input = given["tool_input"]
        tool_input = {} unless tool_input.is_a?(Hash)
        @paths = named(tool_input).filter_map { project.harness.path_in_project(it) } #: Array[String]
        freeze
      end

      # The carrier kinds of the files the call would edit, in the order it names them, each once: none when there
      # is no session, no file in the project, or no kind a host loads by itself.
      #: () -> Array[String]
      def kinds
        return [] unless @context && @paths.any?

        pi = @project.pi.resources(running_in_pi: @running_in_pi)
        @paths.map { |path| pi&.practice_for(path) || CarrierKind.new(path).name }.uniq - [CarrierKind::NONE]
      end

      # The entry point of the checkout of this tool's source the call runs in, by the folder the hook names, or nil.
      #: () -> String?
      def checkout_entry_point
        cwd = @cwd
        cwd && Data::SourceCheckout.entry_point_around(cwd)
      end

      private

      # The full paths the call names: an edit's file, or the files a shell command writes, placed by its folder.
      #: (Hash[untyped, untyped]) -> Array[String]
      def named(tool_input)
        file = tool_input["file_path"]
        return [file] if file.is_a?(String)

        command = tool_input["command"]
        cwd = @cwd
        return [] unless command.is_a?(String) && cwd

        ShellCommandWrites.new(command).paths.map { it.start_with?("/") ? it : "#{cwd}/#{it}" }
      end

      # The context given names, as a folder name, or nil when it names no plain session id.
      #: (Hash[untyped, untyped]) -> String?
      def context_of(given)
        session = plain(given["session_id"])
        session && [session, plain(given["agent_id"])].compact.join(".")
      end

      # value when it is a plain id, else nil.
      #: (untyped) -> String?
      def plain(value) = value.is_a?(String) && CarrierPagesShown::PLAIN.match?(value) ? value : nil

      # value when it is a full path, else nil.
      #: (untyped) -> String?
      def full_path(value) = value.is_a?(String) && value.start_with?("/") ? value : nil

      #: (String) -> untyped
      def parsed(text)
        JSON.parse(text)
      rescue JSON::ParserError
        nil
      end
    end
  end
end
