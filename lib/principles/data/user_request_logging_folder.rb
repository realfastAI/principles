# typed: strict
# frozen_string_literal: true

require "fileutils"
require_relative "request_logging_folder"

module Principles
  # Every file and process this tool reads or writes. data/CLAUDE.md owns the boundary.
  module Data
    # The user-level folder the host writes every project's requests to while request logging is on in the user's own
    # settings: this user's state, outside every repository, so no project's working tree holds another's requests.
    class UserRequestLoggingFolder
      # The folder under the user's state folder: XDG_STATE_HOME when set, or else .local/state in the home directory.
      #: (?Hash[String, String], ?home: String) -> UserRequestLoggingFolder
      def self.from_environment(environment = ENV.to_h, home: Dir.home)
        state = environment["XDG_STATE_HOME"].to_s
        new(File.join(state.empty? ? File.join(home, ".local", "state") : state, "principles", "request-logging"))
      end

      #: String
      attr_reader :path

      #: (String) -> void
      def initialize(path)
        @path = path
        freeze
      end

      #: () -> bool
      def exist? = File.directory?(@path)

      # Makes the folder and its requests/, each readable only by this user, tightening either that was wider, since
      # the host writes each request readable by every user (022 F2); gives whether the folder was new.
      #: () -> bool
      def create
        made = !exist?
        [@path, requests_path].each do |folder|
          FileUtils.mkdir_p(folder)
          File.chmod(0o700, folder)
        end
        made
      end

      # The host's requests/ folder here, where it writes every project's requests.
      #: () -> CapturedRequests
      def requests = CapturedRequests.new(requests_path)

      # The host's requests/ folder here, by its path, as the user's settings name it.
      #: () -> String
      def requests_path = File.join(@path, RequestLoggingFolder::REQUESTS)

      # The request-logging folder of the checkout at root, which holds the sessions registered to its repository.
      #: (String) -> RequestLoggingFolder
      def registry_folder(root) = RequestLoggingFolder.new(root)

      # The main checkouts whose hook registered a session, one root a line, so a prune can read every registry.
      PROJECTS = "projects"

      # Each main checkout listed, in the order it was added; none while the list is absent.
      #: () -> Array[String]
      def project_roots
        path = File.join(@path, PROJECTS)
        File.file?(path) ? File.readlines(path, chomp: true).reject(&:empty?) : []
      end

      # Adds root to the end of the list.
      #: (String) -> void
      def add_project_root(root)
        File.open(File.join(@path, PROJECTS), "a", 0o600) { it.write("#{root}\n") }
      end
    end
  end
end
