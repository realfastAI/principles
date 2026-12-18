# typed: strict
# frozen_string_literal: true

require_relative "invocation"
require_relative "logged_request_status_meanings"
require_relative "members_in_logged_requests_result"
require_relative "prompts"
require_relative "request_part"
require_relative "requests_gone"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # What a full audit's request prints from the logged requests, so the agent judging each
    # member sees whether its text reached the agent's context: here, while none is captured, the one line saying how
    # to capture them; while git might commit them or a tool the scan runs is missing, why none is read; and else how
    # far each judged member's text reached them.
    class LoggedRequestsEvidence
      # The part this prints, by the name the request prints it under and start-audit --part takes.
      PART = "logged_requests" #: String

      #: (Invocation) -> void
      def initialize(invocation)
        @invocation = invocation
        freeze
      end

      # The request's part saying that no request is captured, and the command that turns capture on.
      #: () -> RequestPart
      def none_captured
        turn_on = @invocation.in_project("turn-on-request-logging")
        fact = Prompts.text("assess-every-member/turn-on-request-logging-to-see-what-reaches-context", turn_on:)
        RequestPart.new(shown: { PART => { "fact" => fact } }, slots: {})
      end

      # The request's part saying that none is captured now, since those that were are gone, as gone says.
      #: (RequestsGone) -> RequestPart
      def none_kept(gone)
        fact = "No logged request is kept here, so nothing shows which members reach the agent's context."
        RequestPart.new(shown: { PART => { "fact" => fact, **gone.to_h } }, slots: {})
      end

      # The members whose text changed since the captured sessions began, each by its id with the short sha and time
      # of its text's last change: newer, after the newest captured request was sent, beside when it was sent; and
      # during, while a captured session ran that no session began after.
      class TextChanges
        #: (newest_request_at: String, newer: Hash[String, [String, String]],
        #|  during: Hash[String, [String, String]]) -> void
        def initialize(newest_request_at:, newer:, during:)
          @newest_request_at = newest_request_at
          @newer = newer
          @during = during
          freeze
        end

        # The fields naming them, each left out while it names no member.
        #: () -> Hash[String, untyped]
        def to_h
          newer = { "newest_request_at" => @newest_request_at, "changed" => shown(@newer) } if @newer.any?
          { "text_newer_than_every_captured_request" => newer,
            "text_changed_while_a_captured_session_ran" => (shown(@during) if @during.any?) }.compact
        end

        private

        # Each member's last change as "SHA at TIME".
        #: (Hash[String, [String, String]]) -> Hash[String, String]
        def shown(changes) = changes.transform_values { |sha, at| "#{sha} at #{at}" }
      end

      # The request's part saying how far each judged member's text reached the captured requests, as reach gives it,
      # with how its model turns' positions were told and what a continuation holds, the command that shows where in
      # the requests one member was seen, its key as KEY, what each status means, and the question that asks the agent
      # to weigh it; given changes, the members whose text changed since the captured sessions began; and, given gone,
      # how many requests were removed.
      #: (Hash[String, untyped], ?changes: TextChanges?, ?gone: RequestsGone) -> RequestPart
      def reached(reach, changes: nil, gone: RequestsGone::NONE)
        detail = @invocation.in_project("show-members-in-logged-requests", options: ["--member", "KEY"])
        weigh = Prompts.text("assess-every-member/weigh-what-reached-the-context")
        shown = reach.merge(asked_about(reach.fetch("seen_only_as_read", [])))
        shown = shown.merge(gone.to_h)
        shown = shown.merge(changes.to_h) if changes
        shown = shown.merge("position_heuristic" => MembersInLoggedRequestsResult::POSITION_HEURISTIC,
                            "what_a_continuation_holds" => MembersInLoggedRequestsResult.what_a_continuation_holds,
                            "detail_with" => detail, "status_meanings" => LoggedRequestStatusMeanings.new.to_h,
                            "weigh" => weigh)
        RequestPart.new(shown: { PART => shown }, slots: {})
      end

      # The member keys in read, each seen only where the agent read, sent or quoted it, under the one question whether
      # the host loads them; nothing while there is none.
      #: (Array[String]) -> Hash[String, untyped]
      def asked_about(read)
        return {} if read.empty?

        question = Prompts.text("assess-every-member/ask-whether-a-member-seen-only-as-read-is-loaded")
        { "seen_only_as_read" => { "members" => read, "question" => question } }
      end

      # What the agent does with the windows.
      CHOOSE = "Scanning the logged requests shows how far each member reached the agent's context. Choose a " \
               "window by its bytes and estimate, and run its read_with: since-last-audit, the requests written " \
               "since this principle's last completed full audit, or all, every one." #: String

      # The request's part for a read of it that chose no window: each window offered, as the model sizes it, by its
      # value, with the command that reads principle_id's part through it, what the estimates rest on, a scan's
      # seconds_before_size and seconds_per_gb, the question asking the agent to choose, and what gone says was removed.
      #: (String, Hash[String, Hash[String, untyped]], seconds_before_size: Integer, seconds_per_gb: Integer,
      #|  gone: RequestsGone) -> RequestPart
      def windows(principle_id, offered, seconds_before_size:, seconds_per_gb:, gone:)
        windows = offered.to_h do |value, sized|
          read_with = @invocation.in_project("start-audit", principle_id,
                                             options: ["--part", PART, "--logged-requests", value])
          [value, sized.merge("read_with" => read_with)]
        end
        RequestPart.new(shown: { PART => { "windows" => windows,
                                           "estimate" => estimate(seconds_before_size, seconds_per_gb),
                                           "choose" => CHOOSE, **gone.to_h } }, slots: {})
      end

      # What the windows' estimates rest on, the seconds before size matters and those per GB, and what could
      # make them wrong.
      #: (Integer, Integer) -> String
      def estimate(before_size, per_gb)
        "Each estimated_seconds of a window holding request files assumes about #{before_size} s plus #{per_gb} s " \
          "per GB of them, measured on one machine; yours may differ. since-last-audit picks request files by " \
          "when each was last written, which copying or restoring the log resets."
      end

      # principle_id's last completed audit, at audited_at, as each fact about the requests since it names it.
      #: (String, String) -> String
      def self.last_audit(principle_id, audited_at) = "#{principle_id}'s last completed audit, at #{audited_at}"

      # The request's part saying that no request kept was sent since principle_id's last completed audit, at
      # audited_at, and what gone says was removed; it can't say that none was sent, since the index may be missing.
      #: (String, String, RequestsGone) -> RequestPart
      def none_since_audit(principle_id, audited_at, gone)
        fact = "None of the logged requests kept was sent since #{self.class.last_audit(principle_id, audited_at)}."
        RequestPart.new(shown: { PART => { "requests" => 0, "fact" => fact, **gone.to_h } }, slots: {})
      end

      # The request's part for a read that leaves the captured requests unscanned, naming the command that reads
      # principle_id's part alone, with why the index gives no bytes for it; it adds no slot to the answer.
      #: (String) -> RequestPart
      def not_scanned(principle_id)
        read_with = @invocation.in_project("start-audit", principle_id, options: ["--part", PART])
        NotScanned.new(shown: { PART => { "read_with" => read_with } }, slots: {})
      end

      # The part a read left unscanned, which the index gives no bytes for, since sizing it would wait on the request
      # files' details.
      class NotScanned < RequestPart
        # Why the index gives no bytes for this part.
        #: () -> String
        def bytes_unknown
          "Reading this part sizes the logged requests before you choose which to scan, so the index does not size " \
            "it; read it with part_command."
        end
      end

      # The request's part saying why no logged request is read, from the refusal a read of them gives: its message
      # as the fact, and its repair.
      #: (Hash[String, untyped]) -> RequestPart
      def unread(refusal)
        RequestPart.new(shown: { PART => { "fact" => refusal.fetch("message"), "repair" => refusal.fetch("repair") } },
                        slots: {})
      end
    end
  end
end
