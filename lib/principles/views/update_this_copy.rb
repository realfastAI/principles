# typed: strict
# frozen_string_literal: true

require_relative "files_too_new"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # What an outdated copy tells its agent: that this copy is too old for a file, the version running, and what brings
    # it up to date, worded for how it is installed. A command the person pastes is the last line and alone on it. It
    # names an install, never a path on this machine.
    class UpdateThisCopy
      # The names the agent fills in where no record gives an install's.
      TO_FILL = { name: "principles@MARKETPLACE", marketplace: "MARKETPLACE", scope: "SCOPE" }
                .freeze #: { name: String, marketplace: String, scope: String }

      # Whom the text asks.
      USER = "the user"

      # Where the line is run, and what then loads the updated copy: Claude Code's /reload-plugins moves the plugin's
      # hooks and commands to it and keeps the conversation, where a restart would end the session's work in hand.
      TERMINAL = "a terminal in this session's folder"
      RELOAD = "type `/reload-plugins` in this session"

      # What updates a gem, and what the next run of a copy that needs no restart is.
      GEM_UPDATE = "gem update principles"
      NEXT_RUN = "The next hook or command runs the new version, with no restart."

      # What updates a checkout, for the user to choose, since it changes files that may be their own.
      MOVE_THE_CHECKOUT = "update this checkout or archive of principles to a later commit, which changes its files."

      # state is what is known of the install: installed, updated, to the version updated_to, gem, checkout or
      # unknown. install is its install name, its marketplace and its scope, or nil when no record gives
      # them.
      #: (version: String, state: String, ?install: { name: String, marketplace: String, scope: String }?,
      #|  ?updated_to: String?) -> void
      def initialize(version:, state:, install: nil, updated_to: nil)
        @version = version
        @state = state
        @install = install
        @updated_to = updated_to
        freeze
      end

      # The whole text, for a copy too old for files. It says that other work goes on, since only a command on one of
      # them, or list-member-problems over every map, is refused.
      #: (FilesTooNew) -> String
      def for(files) = "#{too_old(files)} Other work can go on. #{how(USER, if_none(files))}"

      # The same as a session starts, where it says when to ask instead: the user's own task, not yet begun, goes first.
      # Every session pays for it, so what to ask if no version is newer waits for the command that still names.
      #: (FilesTooNew) -> String
      def at_session_start(files) = "#{too_old(files)} #{as_it_starts("#{USER}, without delaying their task,")}"

      # The same once the conversation goes on, when the user was asked as it started: only that this copy is still too
      # old, and command, which prints the rest, since a compaction may have dropped it.
      #: (FilesTooNew, String) -> String
      def still(files, command)
        "This copy of principles, #{@version}, is still too old to #{files.undone}. If the user was not asked to " \
          "update it, this says how:\n#{command}"
      end

      # The line saying the plugin was updated while this copy ran, which a reload loads; nil unless it was.
      #: () -> String?
      def newer_installed
        "The plugin is updated to #{@updated_to}, but this session runs #{@version}: ask #{USER} to #{RELOAD}." if
          @state == "updated"
      end

      # The same without naming files, beside some already said to wait on an upgrade.
      #: (FilesTooNew) -> String
      def steps(files) = "This copy of principles is #{@version}#{files.needed}. #{how(USER, if_none(files))}"

      private

      #: (FilesTooNew) -> String
      def too_old(files)
        "This copy of principles, #{@version}, is too old to #{files.undone}. #{files.undamaged}"
      end

      # What to ask, as a further sentence, once the user finds no version newer.
      #: (FilesTooNew) -> String
      def if_none(files) = " If no version is newer, #{files.ask_the_writer}"

      # What to do as a session starts, where no command was run to run again. A gem's or a checkout's next run is the
      # new copy, so nothing restarts.
      #: (String) -> String
      def as_it_starts(user)
        case @state
        when "gem" then "Ask #{user} to run the line below in a terminal. #{NEXT_RUN}\n#{GEM_UPDATE}"
        when "checkout"
          "Ask #{user} whether to #{MOVE_THE_CHECKOUT} #{NEXT_RUN}"
        else how(user, "")
        end
      end

      # What to do, asking user for what only they can, with if_none after the line to run.
      #: (String, String) -> String
      def how(user, if_none)
        case @state
        when "installed" then installed(user, if_none)
        when "updated" then "The principles plugin is already updated to #{@updated_to}: ask #{user} to #{RELOAD}."
        when "gem" then gem(user, if_none)
        when "checkout"
          "Ask #{user} whether to #{MOVE_THE_CHECKOUT} Once it is updated, run the command again."
        else unknown(user)
        end
      end

      # A project's install is the one updated only from inside that project: from elsewhere the host updates the first
      # project it recorded, and says it worked.
      #: (String, String) -> String
      def installed(user, if_none)
        "Ask #{user} to run the line below in #{TERMINAL}, then #{RELOAD}.#{if_none}\n#{update(@install || TO_FILL)}"
      end

      # A gem's next run is the new copy, so nothing restarts.
      #: (String, String) -> String
      def gem(user, if_none)
        "Ask #{user} to run the line below in a terminal, then run the command again.#{if_none}\n#{GEM_UPDATE}"
      end

      #: (String) -> String
      def unknown(user)
        "No install record names this copy, so first fill in the line below from what `claude plugin list` shows " \
          "for principles. Then ask #{user} to run it in #{TERMINAL}, and #{RELOAD}.\n#{update(TO_FILL)}"
      end

      #: ({ name: String, marketplace: String, scope: String }) -> String
      def update(install)
        "claude plugin marketplace update #{install[:marketplace]} && claude plugin update #{install[:name]} " \
          "--scope #{install[:scope]}"
      end
    end
  end
end
