# typed: strict
# frozen_string_literal: true

require_relative "../data/claude_code_home"
require_relative "../data/user_request_logging_folder"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The env entries in the user's own Claude Code settings that turn request logging on for every session they
    # start, from the Desktop app and IDEs as from a terminal. This tool prints them and never writes those settings:
    # they are the user's to edit (022 F1).
    class UserSettingsEntries
      # The entries that switch the host's telemetry on and its exporters off, which the user may have set for
      # telemetry of their own, so only they know whether one was added for request logging.
      TELEMETRY_AND_EXPORTERS = %w[CLAUDE_CODE_ENABLE_TELEMETRY OTEL_METRICS_EXPORTER OTEL_LOGS_EXPORTER
                                   OTEL_TRACES_EXPORTER].freeze #: Array[String]

      #: (Data::ClaudeCodeHome, Data::UserRequestLoggingFolder) -> void
      def initialize(claude_code, user_folder)
        @claude_code = claude_code
        @user_folder = user_folder
        freeze
      end

      # The user's settings file, under CLAUDE_CONFIG_DIR when set.
      #: () -> String
      def settings_file = @claude_code.settings_file

      # The entry that is request logging's alone: the host writes each request's body to the user-level folder.
      #: () -> Hash[String, String]
      def own = { "OTEL_LOG_RAW_API_BODIES" => "file:#{@user_folder.requests_path}" }

      # The entries that turn request logging on: telemetry on, so the host logs each request's body, the entry of its
      # own, and each exporter none, so nothing leaves the machine, apart from an exporter the user's settings set,
      # which stays theirs; every exporter when those settings cannot be read.
      #: () -> Hash[String, String]
      def to_add
        set = @claude_code.settings_env_keys || []
        { "CLAUDE_CODE_ENABLE_TELEMETRY" => "1", **own,
          **(TELEMETRY_AND_EXPORTERS.drop(1) - set).to_h { [it, "none"] } }
      end

      # Whether the user's settings have the host log every session's requests, as the entry of request logging's own
      # says; taken as so when they cannot be read, since then nothing is known.
      #: () -> bool
      def log_every_session?
        set = @claude_code.settings_env_keys
        set.nil? || set.include?(own.keys.first)
      end

      # Whether the user's settings file is there but cannot be read as settings, so every exporter entry is printed.
      #: () -> bool
      def settings_unreadable? = @claude_code.settings_env_keys.nil?
    end
  end
end
