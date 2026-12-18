# typed: strict
# frozen_string_literal: true

require "json"
require_relative "request_logging_switch"
require_relative "../data/request_logging_folder"
require_relative "../data/user_request_logging_folder"
require_relative "../data/repository"
require_relative "request_logging"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The sessions registered to this project while request logging is on in the user's own settings, which write
    # every project's requests to one user-level folder: a scan keeps a request only when its session is registered
    # here. The session-start hook registers each session from the session_id and cwd its documented input gives,
    # never from a request's text (022 F4, F5). The registry is the repository's main checkout's, so a worktree's
    # sessions stay registered once it is removed, and every checkout reads the same one (022 F8).
    class SessionRegistry
      #: (Data::UserRequestLoggingFolder, Data::Repository) -> void
      def initialize(user_folder, repository)
        @user_folder = user_folder
        @repository = repository
        freeze
      end

      # Records session_id, started in cwd, once, while the user-level folder exists, writing the folder's .gitignore
      # first so the registry is never where git could commit it. A write that fails registers nothing and says
      # nothing, since the hook running this prints nothing of it.
      #: (session_id: String?, cwd: String?) -> void
      def register(session_id:, cwd:)
        return unless session_id && cwd && @user_folder.exist?

        root = @repository.main_checkout_root
        folder = @user_folder.registry_folder(root)
        guard(folder)
        @user_folder.add_project_root(root) unless @user_folder.project_roots.include?(root)
        return if session_ids(folder).include?(session_id)

        folder.append_to_registry(JSON.generate("session_id" => session_id, "cwd" => cwd))
      rescue SystemCallError
        nil
      end

      # Each session registered, in the order it was.
      #: (?Data::RequestLoggingFolder) -> Array[String]
      def session_ids(folder = registry_folder) = folder.registered_session_ids

      private

      # The main checkout's request-logging folder, asking git for it only when called.
      #: () -> Data::RequestLoggingFolder
      def registry_folder = @user_folder.registry_folder(@repository.main_checkout_root)

      #: (Data::RequestLoggingFolder) -> void
      def guard(folder)
        ignore = Data::RequestLoggingFolder::IGNORE
        folder.write(ignore, RequestLoggingSwitch::IGNORE_EVERYTHING) unless folder.files.include?(ignore)
      end
    end
  end
end
