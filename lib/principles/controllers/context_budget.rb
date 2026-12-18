# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../models/members_in_logged_requests"
require_relative "../models/members_by_part"
require_relative "../models/session_trend"
require_relative "../views/context_budget_result"
require_relative "../views/requests_gone"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # show-context-budget: for each turn the agent opened, as the host captured its request under
    # .principles/request-logging/requests/, how much of the context the host loaded before the work started, in
    # bytes beside the host's own token count. It writes nothing.
    class ContextBudget < Command
      # CommandRoutes routes only show-context-budget here.
      #: (String, String?, Hash[String, untyped]) -> untyped
      def call(command, _id, options)
        naming_the_executable do
          @tool.feature(command).refuse_while_off
          session = options["session"]
          sessions = measured(only(turn_openings, session), listing: !session.nil?)
          view = Views::ContextBudgetResult.new(gone:)
          options["short"] ? view.short(sessions) : view.result(sessions)
        end
      end

      private

      # How many requests were removed from the log, so that a turn one of them opened is not taken for none.
      #: () -> Views::RequestsGone
      def gone = Views::RequestsGone.new(**@project.request_logging.captured.gone)

      # Each captured turn opening, by session, with the bytes of mapped members' text each sent.
      #: () -> Array[[String?, Array[Models::TurnOpening]]]
      def turn_openings = @project.request_logging.turn_openings(Models::MembersInLoggedRequests.mapped_in(@project))

      # Each session as plain values: its id, its trend, its last turn opening with the members it sent, the members
      # its turn openings sent all told, and, when listing, each turn opening with the members it sent.
      #: (Array[[String?, Array[Models::TurnOpening]]], listing: bool) -> Array[Views::ContextBudgetResult::session]
      def measured(openings, listing:)
        openings.map do |session, opened|
          [session, Models::SessionTrend.new(opened).to_h, opened.fetch(-1).with_members,
           Models::MembersByPart.together(opened.map(&:members)).to_a, (opened.map(&:with_members) if listing)]
        end
      end

      # openings, by session, only session's where one is named; refused as unknown_session, naming the sessions
      # there are, where none is that session, since an empty list would read as a session with no turns.
      #: (Array[[String?, Array[Models::TurnOpening]]], String?) -> Array[[String?, Array[Models::TurnOpening]]]
      def only(openings, session)
        return openings unless session

        held = openings.select { |id, _| id == session }
        return held unless held.empty?

        refusal = Error.new("unknown_session", "No logged turn opening was sent in session #{session}",
                            "Give --session one of the sessions listed, or leave it out to show every session.")
        raise refusal.including("sessions" => openings.filter_map(&:first))
      end
    end
  end
end
