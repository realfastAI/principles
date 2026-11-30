# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "../data/user_request_logging_folder"
require_relative "captured_sessions"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The requests in the user-level folder, where the host writes every project's while request logging is on in
    # the user's own settings: each session in it belongs to a project only once that project's hook registered it,
    # so a session no listed project registered is pruned, and only counted (022 F8).
    class UserLoggedRequests
      # What a prune removed: how many sessions, and their files and bytes.
      class Pruned
        #: Integer
        attr_reader :sessions
        #: CapturedSessions::Tally
        attr_reader :tally

        # sessions is how many sessions lost a file, and files each file removed.
        #: (Integer, Array[Data::CapturedRequests::CapturedFile]) -> void
        def initialize(sessions, files)
          @sessions = sessions
          @tally = CapturedSessions::Tally.new(files: files.size, bytes: files.sum(&:bytes)) #: CapturedSessions::Tally
          freeze
        end

        #: () -> Hash[String, Integer]
        def to_h = { "sessions" => @sessions, **@tally.to_h }
      end

      NONE = Pruned.new(0, []) #: Pruned

      #: (Data::UserRequestLoggingFolder) -> void
      def initialize(user_folder)
        @user_folder = user_folder
        freeze
      end

      # Removes the files of each session the host's index names that no listed project registered, leaving a file
      # a registered session's line also names, and every request no index line names, since one may be a running
      # session's request in flight. It prunes nothing while no project is listed, and nothing at all while any
      # listed registry cannot be read, since a session it holds would be removed as no one's.
      # A file it cannot remove stops it, and it counts only what it removed.
      #: () -> Pruned
      def prune
        registered = registered_sessions or return NONE
        requests = @user_folder.requests
        everything = CapturedSessions.new(requests.captured_files, requests.index_lines)
        unregistered = everything.session_ids - registered
        removed = removed(requests, everything.of(unregistered).files_apart_from(everything.of(registered)))
        Pruned.new(losing_a_file(everything, unregistered, removed), removed)
      rescue Error, SystemCallError
        NONE
      end

      private

      # How many of sessions lost one of the files removed.
      #: (CapturedSessions, Array[String], Array[Data::CapturedRequests::CapturedFile]) -> Integer
      def losing_a_file(everything, sessions, removed)
        names = removed.map(&:name)
        sessions.count { |id| everything.of([id]).file_names.intersect?(names) }
      end

      # Each of files removed from requests, in order, until one cannot be.
      #: (Data::CapturedRequests, Array[Data::CapturedRequests::CapturedFile])
      #|   -> Array[Data::CapturedRequests::CapturedFile]
      def removed(requests, files)
        done = [] #: Array[Data::CapturedRequests::CapturedFile]
        files.each do |file|
          requests.remove_request(file.name)
          done << file
        end
        done
      rescue SystemCallError
        done || []
      end

      # Every session a listed project registered, or nil while no project is listed.
      #: () -> Array[String]?
      def registered_sessions
        roots = @user_folder.exist? ? @user_folder.project_roots : []
        roots.flat_map { |root| @user_folder.registry_folder(root).registered_session_ids } unless roots.empty?
      end
    end
  end
end
