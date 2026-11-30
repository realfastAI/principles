# typed: strict
# frozen_string_literal: true

require "json"

module Principles
  # Every file and process this tool reads or writes. data/CLAUDE.md owns the boundary.
  module Data
    # The names of the env entries a Claude Code settings file sets, never their values, since the file can hold the
    # user's tokens.
    module SettingsEnvKeys
      # Each name the text's env sets, none when it sets no env, or nil when the text is not a JSON object whose env
      # is an object.
      #: (String) -> Array[String]?
      def self.of(text)
        settings = JSON.parse(text)
        return nil unless settings.is_a?(Hash)

        env = settings.fetch("env", {})
        env.is_a?(Hash) ? env.keys : nil
      rescue JSON::ParserError
        nil
      end
    end
  end
end
