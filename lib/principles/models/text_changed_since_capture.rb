# typed: strict
# frozen_string_literal: true

require_relative "request_time"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Members whose text changed since the captured sessions loaded it, by when each session began and when the newest
    # request was sent. No captured request can hold text committed after the newest one, so what the requests show of
    # such a member is its earlier text. A member changed while a session ran, with no session begun since, may or may
    # not have been reloaded as that session resumed; the times alone do not say, so the agent weighs it.
    class TextChangedSinceCapture
      # began is when each captured session sent its first request, and newest when the newest request was sent, as
      # CapturedSessions gives them, nil when none gave a time.
      #: (Project, began: Array[String], newest: String?) -> void
      def initialize(project, began:, newest:)
        @project = project
        @began = began.map { RequestTime.new(it) } #: Array[RequestTime]
        @newest = RequestTime.new(newest) #: RequestTime
        freeze
      end

      # Of members, each a project's member whose text a commit on HEAD's first-parent line last changed since the
      # captured sessions began, by its id with that commit's short sha and when it was authored, in UTC: first those
      # changed after the newest captured request was sent, then those changed while a session ran that no session
      # began after; none outside git, with no request timed, or for a member no commit holds as it is now.
      #: (Array[Member]) -> [Hash[String, [String, String]], Hash[String, [String, String]]]
      def changed(members)
        return [{}, {}] unless @newest.utc && @project.history.inside_git?

        changes = members.filter_map { |member| last_change(member) }
        newer, during = changes.reject { |_, at| @began.any? { it > at } }.partition { |_, at| at > @newest }
        [shown(newer), shown(during)]
      end

      private

      # member's id with when its text last changed and the commit that changed it.
      #: (Member) -> [String, RequestTime, String]?
      def last_change(member)
        locator = member.locator
        last = @project.history.text_last_changed(@project.located_text(locator).path,
                                                  @project.member_text(locator)) or return
        [member.id, RequestTime.new(last.fetch("authored_at")), last.fetch("commit")]
      end

      # Each change by member id, as its commit and when it was authored, in UTC.
      #: (Array[[String, RequestTime, String]]) -> Hash[String, [String, String]]
      def shown(changes) = changes.to_h { |id, at, commit| [id, [commit, at.utc.to_s]] }
    end
  end
end
