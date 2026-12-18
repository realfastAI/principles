# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "request_logging_guard"
require_relative "request_log_prune"
require_relative "request_log_size"
require_relative "request_logging_switch"
require_relative "user_logged_requests"
require_relative "../data/request_logging_folder"
require_relative "../data/project_files"
require_relative "../data/user_request_logging_folder"
require_relative "captured_sessions"
require_relative "logged_request_scan_completeness"
require_relative "logged_request_reach"
require_relative "member_reach"
require_relative "request_kind"
require_relative "kept_sessions"
require_relative "logged_requests_here"
require_relative "members_in_logged_requests"
require_relative "turn_opening"
require_relative "session_launch"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The project's logged requests: each request the host sends, written into a folder git must ignore, since a
    # request holds the session's whole working context. Each command here checks first that git ignores the folder
    # and every file in it, and refuses otherwise; this is the one guard they share.
    class RequestLogging
      # What a scan reports: how many members have each status, each member with where it was seen, the requests
      # with no query_source, those quoting a logged request, the requests by kind, the model turns by turn
      # position, the requests it could not read, and how complete it was.
      #: type report = { members_by_status: Hash[String, Integer], members: Array[Hash[String, untyped]],
      #|                 orphans: Integer, quoting_requests: Array[String], requests_by_kind: Hash[String, Integer],
      #|                 model_turns_by_position: Hash[String, Integer],
      #|                 model_turns_by_query_source: Hash[String, Hash[String, Integer]],
      #|                 unreadable: Array[Hash[String, String]], completeness: Hash[String, untyped] }

      # registry is the sessions registered here while request logging is on in the user's own settings, which have
      # the host write every project's requests to user_folder.
      #: (Data::RequestLoggingFolder, Data::ProjectFiles, ?registry: SessionRegistry?,
      #|  ?user_folder: Data::UserRequestLoggingFolder?) -> void
      def initialize(folder, files, registry: nil, user_folder: nil)
        @folder = folder
        @guard = RequestLoggingGuard.new(folder, files) #: RequestLoggingGuard
        @size = RequestLogSize.new(folder) #: RequestLogSize
        @switch = RequestLoggingSwitch.new(folder, @guard, @size) #: RequestLoggingSwitch
        @registry = registry
        @user_folder = user_folder
        @here = LoggedRequestsHere.new(folder, registry:, user_folder:) #: LoggedRequestsHere
        freeze
      end

      # The size of the project's own log, and its limit.
      #: RequestLogSize
      attr_reader :size

      # Turns request logging on here, with the log's size limited as max_gb asks, as RequestLoggingSwitch says, and
      # gives the paths it wrote.
      #: (?max_gb: String?) -> Array[String]
      def turn_on(max_gb: nil) = @switch.turn_on(RequestedSizeLimit.new(max_gb))

      # Turns it off, as RequestLoggingSwitch says, and gives the paths it wrote and removed.
      #: () -> { wrote: Array[String], removed: Array[String] }
      def turn_off = @switch.turn_off

      # Whether wrote, the paths turning on gives, holds the launch file, which it leaves as it is when it logs already.
      #: (Array[String]) -> bool
      def launch_file_written?(wrote) = wrote.include?(@folder.relative(Data::RequestLoggingFolder::SETTINGS))

      # The launch file, by its absolute path, as the host is started with it.
      #: () -> String
      def launch_file = @switch.launch_file

      # What is read of this session's logging, as SessionLaunch says, or :user_settings where it reads :off or
      # :unlogged but the user's own settings name request logging's entry, so every session they start is logged.
      #: (cwd: String?, user_settings: bool) { () -> Array[String]? } -> Symbol
      def session_state(cwd:, user_settings:, &ancestry)
        state = session_launch.state(cwd:, &ancestry)
        user_settings && %i[off unlogged].include?(state) ? :user_settings : state
      end

      # How the host running this session was launched, against the launch file.
      #: () -> SessionLaunch
      def session_launch = SessionLaunch.new(@folder)

      # Whether no request is captured, so nothing shows which members reach the context: the folder is not there, or
      # holds no request yet. Refuses while the folder is unguarded.
      #: () -> bool
      def none_captured?
        return true unless @folder.exist?

        refuse_while_unguarded
        !@here.any_request?
      end

      # Whether request logging is in use here: its folder is, turned on or holding requests kept from before.
      #: () -> bool
      def in_use? = @folder.exist?

      # What the host captured, once the guard passes.
      #: () -> CapturedSessions
      def captured
        refuse_while_unguarded
        @here.captured
      end

      # Removes the host's files of every session but the newest keep_sessions, 5 unless given, and gives the paths it
      # removed. Refuses while the folder is unguarded, and a count that is not a whole number, before removing any.
      #: (keep_sessions: String?) -> Array[String]
      def remove(keep_sessions:)
        refuse_while_unguarded
        names = captured.older_than_newest(KeptSessions.new(keep_sessions).count)
        requests, = read
        names.each { |name| requests.remove_request(name) }
        names.map { |name| requests.shown(name) }
      end

      # Makes the user-level folder the host writes every project's requests to, readable only by the user, and gives
      # it when it was new; none while there is no user-level folder to make.
      #: () -> Array[String]
      def make_user_folder
        user = @user_folder or return []
        user.create ? [user.path] : []
      end

      # Removes the project's own oldest logged requests over the log's size limit, as RequestLogPrune says.
      #: (?clock: ^() -> (Float | Integer)) -> void
      def remove_oldest_over_limit(clock: TimeBudget::MONOTONIC)
        RequestLogPrune.new(@folder, @guard, @size, clock:).run
      end

      # Registers session_id, started in cwd, to the project while request logging is on in the user's own settings,
      # as SessionRegistry says.
      #: (session_id: String?, cwd: String?) -> void
      def register_session(session_id:, cwd:) = @registry&.register(session_id: session_id, cwd: cwd)

      # Removes the user-level folder's sessions no listed project registered, as UserLoggedRequests says; none while
      # there is no user-level folder to read.
      #: () -> UserLoggedRequests::Pruned
      def prune_unregistered
        user = @user_folder
        user ? UserLoggedRequests.new(user).prune : UserLoggedRequests::NONE
      end

      # Refuses while the folder exists unguarded, as RequestLoggingGuard says.
      #: () -> void
      def refuse_while_unguarded = @guard.refuse_while_unguarded

      # The refusal a read gives while the folder exists unguarded, or nil, as RequestLoggingGuard says.
      #: () -> Error?
      def unguarded_refusal = @guard.unguarded_refusal

      # Where each of members' text was seen in the captured requests, scanned by jq and rg, once the folder is
      # guarded.
      # Each request that is not whole JSON is named under unreadable, with its reason, since what it held is unknown,
      # and completeness says how many requests and strings the scan read, and whether it read every request through.
      #: (MembersInLoggedRequests)
      #|   -> report
      def members_seen(members) = scanned(members, nil).first

      # The report members_seen gives, but each member's reach in place of its places, as MemberReach lists it, so
      # the report is bounded by the members mapped rather than growing with every request that holds them.
      #: (MembersInLoggedRequests)
      #|   -> report
      def members_reached(members)
        seen = members_seen(members)
        seen.merge(members: seen[:members].map { MemberReach.new(it).listed })
      end

      # How far each of members' text reached the captured requests, compactly, from one scan, once the folder is
      # guarded; carried names the members an audit carries forward. Given written_after, only the requests written
      # after it are read.
      #: (MembersInLoggedRequests, ?carried: Array[String], ?written_after: Time?) -> LoggedRequestReach
      def reach(members, carried: [], written_after: nil)
        seen, read_whole = scanned(members, written_after)
        turns = { model_turns_by_position: seen[:model_turns_by_position],
                  model_turns_by_query_source: seen[:model_turns_by_query_source] }
        LoggedRequestReach.new(seen[:members], scanned: read_whole, unreadable: seen[:unreadable].size, carried:,
                                               model_turns: turns)
      end

      # When each kept captured session began, and when the newest kept request was sent, as CapturedSessions gives
      # them, from one read, once the folder is guarded.
      #: () -> [Array[String], String?]
      def capture_times = captured.then { [it.sessions_began, it.newest_request_sent] }

      # Whether no captured request file was written after time, from the files' details alone.
      #: (Time) -> bool
      def none_written_after?(time) = captured.requests_written_after(time).empty?

      # Each captured turn opening, by session, as TurnOpening gives them, with the bytes of members' text each sent,
      # from one scan, once the folder is guarded.
      #: (MembersInLoggedRequests) -> Array[[String?, Array[TurnOpening]]]
      def turn_openings(members)
        scan = captured_scan
        requests = RequestKind.labelled(scan)
        seen, deferred = members_opening(requests, members)
        TurnOpening.by_session(requests, scan, MembersByPart.by_request(seen, deferred))
      end

      # Which folder the commands here read, and what the project's own folder holds unread, as LoggedRequestsHere says.
      #: () -> Hash[String, untyped]
      def folders = @here.folders

      private

      # The scan of the requests read, as LoggedRequestsHere chooses them, given written_after those written after
      # it alone, once the guard passes.
      #: (?Time?) -> Data::LoggedRequestScan
      def captured_scan(written_after = nil)
        refuse_while_unguarded
        @here.scan(written_after:)
      end

      # Where each of members' text was seen in the turn openings among requests, as members_seen gives it, and each
      # tool they defer loading, from a scan of those requests alone, since the rest are not measured and scanning
      # them took most of the read's time.
      #: (Array[Hash[String, String?]], MembersInLoggedRequests)
      #|   -> [Array[Hash[String, untyped]], Array[[String, String]]]
      def members_opening(requests, members)
        opened = requests.select { it["turn_position"] == "turn_opening" }
        scan = read.first.scan(only: opened.map { it.fetch("file").to_s })
        deferred = scan.deferred_tools
        [members.report(opened, scan.matches(members.patterns).found, deferred).fetch(:members), deferred]
      end

      # The requests the commands here read, and the sessions they keep, as LoggedRequestsHere says.
      #: () -> [Data::CapturedRequests, Array[String]?]
      def read = @here.read

      # Where each of members' text was seen, as members_seen gives it, and how many requests the scan read whole,
      # listed once the match has run, so one deleted while it ran is not counted as read.
      #: (MembersInLoggedRequests, Time?)
      #|   -> [report, Integer]
      def scanned(members, written_after)
        scan = captured_scan(written_after)
        matched = scan.matches(members.patterns)
        requests = RequestKind.labelled(scan)
        read = LoggedRequestScanCompleteness.of(scan, matched)
        report = members.report(requests, matched.found, scan.deferred_tools)
        [{ **report, unreadable: read.unreadable, completeness: read.to_h }, requests.size - read.unreadable.size]
      end
    end
  end
end
