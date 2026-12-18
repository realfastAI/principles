# typed: strict
# frozen_string_literal: true

require_relative "../data/request_logging_folder"
require_relative "../error"
require_relative "carrier_kind"
require_relative "distinctive_lines"
require_relative "measured_line"
require_relative "member"
require_relative "member_text_as_sent"
require_relative "misspelt_member_id"
require_relative "request_channel"
require_relative "request_kind"
require_relative "request_time"
require_relative "turn_position"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Which mapped members' text the captured requests hold. Each member is measured by its lines long enough to be
    # told apart from common text and held in no other mapped file, its leading indentation stripped since a host may
    # re-indent; rg finds the decoded request lines holding one, and each member is reported by where its lines were
    # seen.
    class MembersInLoggedRequests
      # The folder a request names when the agent read or named a captured request in it, so what is found there may
      # be a quote of an earlier request rather than what the host loaded. rg finds lines holding it; only one naming a
      # request file in it counts, since a member may document the folder itself.
      QUOTED = "#{Data::RequestLoggingFolder::FOLDER}/#{Data::RequestLoggingFolder::REQUESTS}/".freeze #: String
      QUOTING = /#{Regexp.escape(QUOTED)}\S*\.request\.json/
      # Each status a member can have, in the order a count of them prints.
      STATUSES = %w[present present_but_not_loaded absent not_a_carrier unmeasurable].freeze #: Array[String]

      # One mapped member: its principle, its key, the member as its map holds it now, the lines it is measured by,
      # as DistinctiveLines gives them, and the kind of carrier its file is.
      class Measured
        #: String
        attr_reader :principle, :member

        #: (principle: String, member: String, mapped: Member, lines: Array[String], carrier: CarrierKind) -> void
        def initialize(principle:, member:, mapped:, lines:, carrier:)
          @principle = principle
          @member = member
          @mapped = mapped
          @lines = lines.dup.freeze #: Array[String]
          @measured = lines.map { MeasuredLine.new(it) }.freeze #: Array[MeasuredLine]
          @carrier = carrier
          freeze
        end

        # Its status, given where it was seen and the tools whose loading the host deferred, each as [request, path]:
        # unmeasurable when it has no line to look for; present once seen in a place the model reads; present but not
        # loaded when seen only inside a deferred tool; else absent, or not a carrier when no host loads its file by
        # itself, since its absence is then expected.
        #: (Array[Hash[String, untyped]], Array[[String, String]]) -> String
        def status(seen, deferred)
          return "unmeasurable" if @lines.empty?
          return @carrier.carrier? ? "absent" : "not_a_carrier" if seen.empty?

          seen.all? { inside_any?(it, deferred) } ? "present_but_not_loaded" : "present"
        end

        # Where its lines were seen among matches, in the order their requests were sent, each place a request, with
        # what requests says of it by file, a path, segment and channel, with the share of its lines there, the bytes
        # of every occurrence of them, how many occurrences there are, and the byte offset of each in its string.
        # holding gives the patterns each matched line holds.
        #: (Array[Data::KeptLine], Hash[String, Hash[String, String?]], Hash[String, Array[String]])
        #|   -> Array[Hash[String, untyped]]
        def seen(matches, requests, holding)
          places = matches.group_by(&:place).filter_map do |(request, path, segment), kept|
            occurring = occurrences(kept, holding)
            next if occurring.empty?

            { "request" => request, **about(requests.fetch(request, {})), "path" => path, "segment" => segment,
              "channel" => RequestChannel.new(path, segment, role: kept.fetch(0).role).to_s, **measures(occurring) }
          end
          in_sent_order(places)
        end

        # Its id, where it is now.
        #: () -> String
        def id = @mapped.id

        # The names it is known by: its key, and its id once a move has left them apart.
        #: () -> Array[String]
        def names = [member, id].uniq

        # Whether name is its key or its id.
        #: (String) -> bool
        def named?(name) = names.include?(name)

        # The fixed string a request line must hold for each of its lines to be found there, as MeasuredLine gives it.
        #: () -> Array[String]
        def searched = @measured.map(&:searched)

        # Whether it has no line long enough to be told apart from common text, so no logged request can show it.
        #: () -> bool
        def too_short? = @lines.empty?

        # The move-member options that widen it, with placeholders to fill, as Member gives them.
        #: () -> String
        def move_placeholders = @mapped.move_placeholders

        private

        # What a place says of the request it is in, from request as the scan labelled it: when it was sent, its
        # query_source, its kind and, for a model turn, its turn position.
        #: (Hash[String, String?]) -> Hash[String, String?]
        def about(request)
          sent = request.slice("request_at", "request_at_from")
          { **sent, "query_source" => request["query_source"], "request_kind" => request["kind"] }
            .merge(request.slice("turn_position"))
        end

        # places in the order their requests were sent, as RequestTime compares them, each keeping the order it was
        # found in among those sent at the same time.
        #: (Array[Hash[String, untyped]]) -> Array[Hash[String, untyped]]
        def in_sent_order(places)
          places.each_with_index.sort_by { |place, found| [RequestTime.new(place["request_at"]), found] }.map(&:first)
        end

        # Whether place, one of where it was seen, lies inside one of tools.
        #: (Hash[String, untyped], Array[[String, String]]) -> bool
        def inside_any?(place, tools)
          tools.any? do |request, path|
            place["request"] == request && (place["path"] == path || place["path"].to_s.start_with?("#{path}."))
          end
        end

        # What occurring, the occurrences of its lines in one place as [line, offset, bytes], measure there: the share
        # of its lines they are, their bytes as sent, each occurrence counted, how many there are, and where each
        # starts.
        #: (Array[[String, Integer, Integer]]) -> Hash[String, untyped]
        def measures(occurring)
          { "share" => occurring.map(&:first).uniq.size.fdiv(@lines.size),
            "bytes" => occurring.sum { |_, _, bytes| bytes }, "count" => occurring.size,
            "offsets" => occurring.map { |_, offset, _| offset }.sort }
        end

        # Each occurrence of its lines in matches, as [line, offset, bytes], offset the byte in its string the
        # occurrence starts at and bytes its size as sent. holding gives the patterns each matched line holds, so only
        # the lines searched by one of those are looked for in it.
        #: (Array[Data::KeptLine], Hash[String, Array[String]]) -> Array[[String, Integer, Integer]]
        def occurrences(matches, holding)
          matches.flat_map do |kept|
            held = holding.fetch(kept.text, [])
            @measured.select { held.include?(it.searched) }.flat_map do |line|
              line.occurrences_in(kept.text).map { |start, bytes| [line.text, kept.offset + start, bytes] }
            end
          end
        end
      end

      # Every mapped member of project, by principle, with its text now.
      #: (Project) -> MembersInLoggedRequests
      def self.mapped_in(project)
        principles = project.principles
        distinctive = distinctive_in(project)
        new(principles.ids.flat_map { |id| measured(project, id, principles.find(id).members, distinctive, &:key) })
      end

      # Every member of project's own files, not a plugin's, whose text has no line long enough to be told apart from
      # common text, so no logged request can show whether it reached the agent; the project widens it with
      # move-member.
      #: (Project) -> Array[Measured]
      def self.too_short_in(project)
        principles = project.principles
        distinctive = distinctive_in(project)
        principles.ids.flat_map do |id|
          measured(project, id, principles.find(id).members.in_project, distinctive, &:key)
        end.select(&:too_short?)
      end

      # The members of map whose ids are in listed, each named by its id as the audit's request lists it.
      #: (Project, Principle, Array[String]) -> MembersInLoggedRequests
      def self.listed_in(project, map, listed)
        new(measured(project, map.id, map.members, distinctive_in(project), &:id).select { listed.include?(it.member) })
      end

      # Each of members of the principle, named as name gives, with the lines of its text now, as a host sends it,
      # that distinctive gives, and the kind of carrier it is.
      #: (Project, String, PrincipleMembers, DistinctiveLines) { (Member) -> String } -> Array[Measured]
      def self.measured(project, principle, members, distinctive, &name)
        loads = project.harness.member_loads(members)
        members.map do |member|
          Measured.new(principle:, member: name.call(member), mapped: member,
                       lines: distinctive.of(text_as_sent(project, member)),
                       carrier: loads.fetch(member.id).carrier_kind)
        end
      end
      private_class_method :measured

      # The lines that tell each mapped member of project apart, judged against every mapped member's text.
      #: (Project) -> DistinctiveLines
      def self.distinctive_in(project)
        principles = project.principles
        DistinctiveLines.new(principles.ids.flat_map do |id|
          principles.find(id).members.map { [it.path, text_as_sent(project, it)] }
        end)
      end
      private_class_method :distinctive_in

      # member's text now, as a host sends it.
      #: (Project, Member) -> String
      def self.text_as_sent(project, member) = MemberTextAsSent.of(project, member.locator).to_s
      private_class_method :text_as_sent

      #: (Array[Measured]) -> void
      def initialize(members)
        @members = members
        freeze
      end

      # Only the members named, each by its key or its id, since show-principle prints a moved member's id, so the scan
      # looks for their lines alone; refused as unknown_member for a name no member has, naming the key or id it is
      # spelled like, since a misspelt one would list nothing.
      #: (Array[String]) -> MembersInLoggedRequests
      def only(names)
        known = @members.flat_map(&:names)
        unknown = names.find { |name| @members.none? { it.named?(name) } }
        raise unknown_member(unknown, known) if unknown

        self.class.new(@members.select { |member| names.any? { member.named?(it) } })
      end

      # Every line a member is measured by, once each, and the logged request's path a quoting request holds, for
      # the scan to find.
      #: () -> Array[String]
      def patterns = [*@members.flat_map(&:searched), QUOTED].uniq

      # How many members have each status, every status counted, then each member with where it was seen, given the
      # scan's requests, each with its kind where its shape was read, its matches and the tools it found deferred, how
      # many requests the index gives no query_source, which requests quote a logged request's path, and how many
      # requests are of each kind, and how many model turns are at each turn position, in all and by query_source.
      #: (Array[Hash[String, String?]], Array[Data::KeptLine], Array[[String, String]])
      #|   -> { members_by_status: Hash[String, Integer], members: Array[Hash[String, untyped]], orphans: Integer,
      #|        quoting_requests: Array[String], requests_by_kind: Hash[String, Integer],
      #|        model_turns_by_position: Hash[String, Integer],
      #|        model_turns_by_query_source: Hash[String, Hash[String, Integer]] }
      def report(requests, matches, deferred)
        members = members_seen(requests, matches, deferred)
        { members_by_status: by_status(members), members: members, orphans: requests.count { it["query_source"].nil? },
          quoting_requests: matches.select { QUOTING.match?(it.text) }.map(&:request).uniq.sort,
          requests_by_kind: RequestKind::NAMES.to_h { |kind| [kind, requests.count { it["kind"] == kind }] },
          model_turns_by_position: TurnPosition.counted(requests),
          model_turns_by_query_source: TurnPosition.counted_by_query_source(requests) }
      end

      private

      # The refusal for name, which is no mapped member's key or id, with the one it is spelled like, if any.
      #: (String, Array[String]) -> Error
      def unknown_member(name, known)
        unknown = "#{name} is not a mapped member's key or id"
        repair = "Run show-members-in-logged-requests without --member to list every member's key."
        closest = MisspeltMemberId.new(name).closest(known)
        return Error.new("unknown_member", unknown, repair) unless closest

        Error.new("unknown_member", "#{unknown}; did you mean #{closest}?", repair).including("did_you_mean" => closest)
      end

      # How many of members, as report lists them, have each status, none left out for having no member.
      #: (Array[Hash[String, untyped]]) -> Hash[String, Integer]
      def by_status(members) = STATUSES.to_h { |status| [status, members.count { it.fetch("status") == status }] }

      #: (Array[Hash[String, String?]], Array[Data::KeptLine], Array[[String, String]])
      #|   -> Array[Hash[String, untyped]]
      def members_seen(requests, matches, deferred)
        by_file = requests.to_h { [it.fetch("file").to_s, with_request_at(it)] }
        holding = patterns_held(matches)
        @members.map do |member|
          seen = member.seen(matches, by_file, holding)
          { "principle" => member.principle, "member" => member.member, **moved_to(member),
            "status" => member.status(seen, deferred), "seen" => seen }
        end
      end

      # request with when it was sent, in UTC, from its index line's timestamp, or nil for none; a request with no
      # index line takes when its file was written, and says so, since a file is written after its request is sent.
      #: (Hash[String, String?]) -> Hash[String, String?]
      def with_request_at(request)
        written = request["written_at"]
        return request.merge("request_at" => RequestTime.new(request["timestamp"]).utc) unless written

        request.merge("request_at" => RequestTime.new(written).utc, "request_at_from" => "file_written")
      end

      # Where member is now, as its id, once a move has left its key naming where it was; nothing while they agree.
      #: (Measured) -> Hash[String, String]
      def moved_to(member) = member.id == member.member ? {} : { "id" => member.id }

      # The patterns each distinct matched line holds. rg names only the leftmost match on a line, so two members
      # sharing a line are both found here. The same member text recurs in every request, so the distinct lines rg
      # matched are few, and this pass over them is bounded by that small set, not by the bodies' size.
      #: (Array[Data::KeptLine]) -> Hash[String, Array[String]]
      def patterns_held(matches)
        all = patterns
        matches.map(&:text).uniq.to_h { |line| [line, all.select { line.include?(it) }] }
      end
    end
  end
end
