# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../models/members_in_logged_requests"
require_relative "../models/request_kind"
require_relative "../views/members_in_logged_requests_result"
require_relative "../views/requests_gone"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # show-members-in-logged-requests: which mapped members' text reached each request the host captured under
    # .principles/request-logging/requests/, so a principle is tuned from what reached the context. It
    # writes nothing.
    class MembersInLoggedRequests < Command
      # CommandRoutes routes only show-members-in-logged-requests here.
      # Each member's reach, or with --places every place it was seen, or with --member the places of the members it
      # names alone, or with --short the counts and one line a member rather than the JSON.
      #: (String, String?, Hash[String, untyped]) -> untyped
      def call(command, _id, options)
        naming_the_executable do
          @tool.feature(command).refuse_while_off
          report = report_for(options)
          view = Views::MembersInLoggedRequestsResult.new(gone:)
          next view.short(report) if options["short"]

          view.result(report, side_call_sources: Models::RequestKind::SIDE_CALL_SOURCES)
        end
      end

      private

      # How many requests were removed from the log, so that a member one of them held is not taken for absent.
      #: () -> Views::RequestsGone
      def gone = Views::RequestsGone.new(**logging.captured.gone)

      # The scan's report in the form options ask for: every place each member --member names was seen, or each
      # member's, or each member's reach.
      #: (Hash[String, untyped]) -> Models::RequestLogging::report
      def report_for(options)
        named = options["member"]
        return logging.members_seen(mapped.only(named)) if named

        options["places"] ? logging.members_seen(mapped) : logging.members_reached(mapped)
      end

      #: () -> Models::RequestLogging
      def logging = @project.request_logging

      # Every mapped member, to measure.
      #: () -> Models::MembersInLoggedRequests
      def mapped = Models::MembersInLoggedRequests.mapped_in(@project)
    end
  end
end
