# typed: strict
# frozen_string_literal: true

require "json"
require_relative "../prose_list"
require_relative "prompts"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # What show-hook-setup prints: each host's file and the hook entries that go in it, for the agent to show the user
    # and write only once the user agrees.
    class HookSetupResult
      # The executable each entry runs: principles as found on PATH, since the running executable's path names the
      # installed version, which an upgrade removes, and Codex asks the user to trust a hook again when it changes.
      EXECUTABLE = "principles"

      # What the agent reads when principles did not start, which no command's exit status 0 says otherwise.
      FAILED = "principles: principles failed to start, so this session gets no report from it: run it with " \
               "--version to see why."

      # A hook's timeout, in seconds, as each host reads it.
      TIMEOUT = 15

      # What an entry whose command cannot run gives the session: its failure line, or nothing from one kept silent.
      NO_REPORT = "would report nothing, or only that principles failed to start"

      # What the result says first when no principles on PATH prints a version, so every entry would fail to start.
      NONE_ON_PATH = "No principles on PATH prints its version, so each entry below #{NO_REPORT}. Install the " \
                     "principles gem where the hooks' shell finds it before writing them.".freeze #: String

      # What the result says first when another version of principles is first on PATH, which each entry would run,
      # and the commands of the entries that copy does not run.
      #: (String, String, String, lacking: Array[String]) -> String
      def self.other_on_path(path, version, running, lacking:)
        runs = if lacking.empty?
                 "which runs each entry's command, so each would report as #{version} does"
               else
                 "which does not run #{ProseList.new(lacking, conjunction: "or")}, so an entry running one " \
                   "it lacks #{NO_REPORT}"
               end
        "The principles on PATH, #{path}, is #{version}, not this #{running}, so each entry below would run " \
          "#{version}, #{runs}. Update or remove that copy before writing them."
      end

      # What show-hook-setup prints in a Pi session, whose extension runs the reports already: no host's entries.
      #: () -> Hash[String, untyped]
      def self.run_by_pi_extension
        { "hosts" => [], "next_action" => Prompts.text("set-principles-up/leave-the-reports-to-the-pi-extension"),
          "wrote" => [] }
      end

      # hosts gives each "host" by name, its "file", why it is "offered" and its "hooks", each with its "event",
      # "matcher" and "command" line, and whether it is "silent" when that cannot run;
      # principles_on_path says what PATH would run in place of this copy, or is nil when it runs this one.
      #: (Array[Hash[String, untyped]], principles_on_path: String?) -> void
      def initialize(hosts, principles_on_path:)
        @hosts = hosts
        @principles_on_path = principles_on_path
        freeze
      end

      # The entries, after what PATH would run in their place, when that is not this copy.
      #: () -> Hash[String, untyped]
      def result
        { **({ "principles_on_path" => @principles_on_path } if @principles_on_path),
          "hosts" => @hosts.map { it.slice("host", "file", "offered").merge("entries" => entries(it)) },
          "next_action" => Prompts.text("set-principles-up/wire-the-report-hooks-with-the-user"), "wrote" => [] }
      end

      private

      # host's entries by event, each hook one matcher group of its event.
      #: (Hash[String, untyped]) -> Hash[String, untyped]
      def entries(host)
        by_event = host.fetch("hooks").group_by { it.fetch("event") }
        { "hooks" => by_event.transform_values { |hooks| hooks.map { group(it) } } }
      end

      # One matcher group, its one handler running hook's command, guarded.
      #: (Hash[String, untyped]) -> Hash[String, untyped]
      def group(hook)
        command = hook.fetch("silent") ? silenced(hook) : guarded(hook.fetch("event"), hook.fetch("command"))
        { "matcher" => hook.fetch("matcher"),
          "hooks" => [{ "type" => "command", "command" => command, "timeout" => TIMEOUT }] }
      end

      # hook's command, which says nothing when it cannot run, since the session-start entry already says so, and
      # exits 0, so the session starts and the edit goes through.
      #: (Hash[String, untyped]) -> String
      def silenced(hook) = "#{EXECUTABLE} #{hook.fetch("command")} 2>/dev/null || true"

      # command, followed by the echo that runs when it exits other than 0, which it never does once started: plain
      # text at session start, and after a call the hook's JSON, since the agent never reads such a hook's plain
      # stdout.
      #: (String, String) -> String
      def guarded(event, command)
        said = if event == "SessionStart"
                 FAILED
               else
                 JSON.generate({ "hookSpecificOutput" => { "hookEventName" => event, "additionalContext" => FAILED } })
               end
        "#{EXECUTABLE} #{command} || echo '#{said}'"
      end
    end
  end
end
