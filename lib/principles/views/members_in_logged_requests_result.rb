# typed: strict
# frozen_string_literal: true

require_relative "logged_request_status_meanings"
require_relative "problem_lines"
require_relative "prompts"
require_relative "requests_gone"
require_relative "../prose_list"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # How many mapped members have each status, so the agent sizes what it reads before reading any member, what each
    # status means, then which mapped members' text the captured requests held, by member, how many requests have no
    # query_source, which requests quote a logged request's path, which the scan could not read through, how complete
    # the scan was, and the files the scan wrote: none.
    class MembersInLoggedRequestsResult
      # The scan's report this prints, as plain values.
      #: type seen = { members_by_status: Hash[String, Integer], members: Array[Hash[String, untyped]],
      #|               orphans: Integer, quoting_requests: Array[String], requests_by_kind: Hash[String, Integer],
      #|               model_turns_by_position: Hash[String, Integer],
      #|               model_turns_by_query_source: Hash[String, Hash[String, Integer]],
      #|               unreadable: Array[Hash[String, String]], completeness: Hash[String, untyped] }

      # How each model turn's position was told, since the host does not say.
      POSITION_HEURISTIC = "Not said by the host: a model turn that continues a thread is mid_turn; any other is " \
                           "told by how its last message ends: turn_opening is user or system text with no tool " \
                           "result, mid_turn ends with a tool result, and unclassified is neither, so outside a " \
                           "thread, text the host adds mid-turn reads as turn_opening." #: String

      # What a request continuing a thread holds, so the agent reads a member's presence there as text added then.
      #: () -> String
      def self.what_a_continuation_holds
        Prompts.text("read-what-reached-the-context/what-a-thread-continuation-holds")
      end

      # gone is what the read says of the requests removed from the log.
      #: (?gone: RequestsGone) -> void
      def initialize(gone: RequestsGone::NONE)
        @gone = gone
        freeze
      end

      # The result from seen, the scan's report, as the request logging gives it, saying how a request's kind was
      # told from side_call_sources, the query_sources whose requests that continue no thread are side calls.
      #: (seen, side_call_sources: Array[String]) -> Hash[String, untyped]
      def result(seen, side_call_sources:)
        { "members_by_status" => seen[:members_by_status], "status_meanings" => LoggedRequestStatusMeanings.new.to_h,
          "members" => seen[:members], "orphans" => seen[:orphans],
          "requests_by_kind" => seen[:requests_by_kind],
          "kind_heuristic" => kind_heuristic(side_call_sources),
          "model_turns_by_position" => seen[:model_turns_by_position],
          "model_turns_by_query_source" => seen[:model_turns_by_query_source],
          "position_heuristic" => POSITION_HEURISTIC,
          "what_a_continuation_holds" => self.class.what_a_continuation_holds,
          "quoting_requests" => seen[:quoting_requests], "unreadable" => seen[:unreadable],
          "completeness" => seen[:completeness], **@gone.to_h, "wrote" => [] }
      end

      # --short: the count of members with each status, with how many requests the scan read, whether it read every one
      # through, since an absence holds only then, how many it could not read, and how many quote a logged request,
      # where a presence may be a quote; then how many requests are gone, while any is; then what a continuation holds;
      # then what each member line says; then one tab-separated line a member: its status, principle, member key, with
      # its id where it is now once moved, the segments it was seen in, and its requests by channel, each or - for none.
      #: (seen) -> Lines
      def short(seen)
        legend = Prompts.text("read-what-reached-the-context/what-each-member-line-says")
        lines = [counts(seen), *@gone.lines, self.class.what_a_continuation_holds, legend,
                 *seen[:members].map { member_line(it) }]
        Lines.new(stdout: lines.map { "#{it}\n" }.join, stderr: "", status: 0)
      end

      private

      # How each request's kind was told, since the host does not say either, with side_call_sources, the
      # query_sources whose requests that continue no thread are side calls, by name.
      #: (Array[String]) -> String
      def kind_heuristic(side_call_sources)
        "Not said by the host: a request that continues a thread, naming the message before it, is a model_turn. " \
          "A request under #{ProseList.new(side_call_sources)} that does not continue a thread is a side_call, a " \
          "label-based exception from one log, observed 2026-11-28, so such a request from a side-call source not " \
          "listed counts as a model turn. Any other request is told by its shape: model_turn lists " \
          "tools, side_call lists none and holds one or two messages, and unclassified is neither."
      end

      # The counts by status, then what the scan read, then the requests by kind and the model turns by position, as
      # short prints it.
      #: (seen) -> String
      def counts(seen)
        completeness = seen[:completeness]
        whole = completeness.fetch("complete") ? "complete" : "not complete"
        read = "#{completeness.fetch("captured")} captured, #{whole}, #{seen[:unreadable].size} unreadable, " \
               "#{seen[:quoting_requests].size} quoting a logged request"
        "#{counted(seen[:members_by_status])}; #{read}; requests by kind: #{counted(seen[:requests_by_kind])}; " \
          "model turns by position: #{counted(seen[:model_turns_by_position])}; " \
          "model turns by query_source (turn_opening/mid_turn/unclassified): #{by_source(seen)}"
      end

      # Each query_source's model turns at each position, as source opening/mid/unclassified, joined by commas, or -
      # for none; each source's counts come in that order, as the report gives every position.
      #: (seen) -> String
      def by_source(seen)
        sources = seen[:model_turns_by_query_source].map { |source, counts| "#{source} #{counts.values.join("/")}" }
        listed(sources)
      end

      # Each of counts as its name and count, joined by commas.
      #: (Hash[String, Integer]) -> String
      def counted(counts) = counts.map { |name, count| "#{name} #{count}" }.join(", ")

      # One member's line: status, principle, member key, with its id where it is now once moved, the distinct
      # segments it was seen in, and how many requests held it by each channel, as channel:count.
      #: (Hash[String, untyped]) -> String
      def member_line(member)
        channels = member.fetch("channels").map { |channel, count| "#{channel}:#{count}" }
        [*member.values_at("status", "principle"), named(member), listed(member.fetch("segments")), listed(channels)]
          .join("\t")
      end

      # items joined by commas, or - for none.
      #: (Array[String]) -> String
      def listed(items) = items.empty? ? "-" : items.join(",")

      # member's key, followed by its id once a move has left the key naming where it was.
      #: (Hash[String, untyped]) -> String
      def named(member)
        key = member.fetch("member")
        member.key?("id") ? "#{key} (now #{member.fetch("id")})" : key
      end
    end
  end
end
