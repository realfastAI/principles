# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "members_to_assess"
require_relative "../models/feature"
require_relative "../models/members_in_logged_requests"
require_relative "../models/text_changed_since_capture"
require_relative "../views/logged_requests_evidence"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # A full audit's logged_requests part, which PartsToRead lists beside the members: how far the listed members'
    # text reached the captured requests, or why nothing shows it.
    class LoggedRequestsPart < Command
      # audit is the audit asked of the principle's map, listing the members its request lists.
      #: (Models::Project, tool: RunningTool, audit: Models::Audit, listing: MembersToAssess::Listing) -> void
      def initialize(project, tool:, audit:, listing:)
        super(project, tool: tool)
        @id = audit.map.id #: String
        @audit = audit
        @listing = listing
      end

      # The part saying how far the listed members' text reached the logged requests, or why
      # nothing shows it: the folder unguarded, which is asked first since every other read of it refuses then; none
      # captured; or a tool the scan runs missing. Unless scanned, the scan itself does not run, and the part holds
      # nothing.
      #: (scanned: bool) -> Views::RequestPart
      def part(scanned:)
        logging = @project.request_logging
        evidence = Views::LoggedRequestsEvidence.new(invocation)
        refusal = logging.unguarded_refusal
        return evidence.unread(refusal.payload) if refusal
        return evidence.none_captured if logging.none_captured?

        scanned_part(logging, evidence, scanned)
      end

      private

      # The part from the scan of the captured requests for the listed members, or why the scan cannot run; unless
      # scanned, the part holding nothing.
      #: (Models::RequestLogging, Views::LoggedRequestsEvidence, bool) -> Views::RequestPart
      def scanned_part(logging, evidence, scanned)
        off = @tool.feature(Models::Feature::LOGGED_REQUEST_SCAN).off_refusal
        return evidence.unread(off.payload) if off
        return evidence.not_scanned(@id) unless scanned

        evidence.reached(logging.reach(measured_members, carried: carried_ids).to_h,
                         changes: changed_since_capture(*logging.capture_times))
      end

      # The listed members whose text changed since the captured sessions began, which began at began, with their
      # last change, as TextChangedSinceCapture splits them, and when the newest request was sent, at newest.
      #: (Array[String], String?) -> Views::LoggedRequestsEvidence::TextChanges
      def changed_since_capture(began, newest)
        listed = @listing.members.map { it.fetch("id") }
        members = @audit.map.members.in_project.select { listed.include?(it.id) }
        newer, during = Models::TextChangedSinceCapture.new(@project, began:, newest:).changed(members)
        Views::LoggedRequestsEvidence::TextChanges.new(newest_request_at: newest.to_s, newer:, during:)
      end

      # The members whose reach the part shows: every one the request lists, carried ones too, each named as it is
      # listed there.
      #: () -> Models::MembersInLoggedRequests
      def measured_members
        Models::MembersInLoggedRequests.listed_in(@project, @audit.map, @listing.members.map { it.fetch("id") })
      end

      # The ids of the members the audit carries forward, which the part marks.
      #: () -> Array[String]
      def carried_ids = @listing.members.select { it["carried_forward"] }.map { it.fetch("id") }
    end
  end
end
