# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "claimed_map_entries"
require_relative "principle"
require_relative "member_moves"
require_relative "declared_member_removals"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The changes a correction declares it made to the map after the audit began: the members it moved,
    # and the members whose role, check, name or reason a fix changed, which each fixed disposition lists in
    # changed_map_entries, and the members fixed dispositions removed. This tool checks them against the
    # map at the base commit, which may also hold
    # members added since, needing no declaration, as a fix maps a member a finding said was missing (T69); whether a
    # change fixes its finding is the agent's judgement.
    class DeclaredMapChanges
      # What a fix lists in changed_map_entries, in place of a member's id, when it changed the principle's description.
      DESCRIPTION = "description" #: String

      # How a correction declares each change a fix made to the map, which stale_map's repair says.
      HOW_TO_DECLARE = "If you moved a member to fix a finding, declare it in #{MemberMoves::PLACE}, as " \
                       "{\"from\": OLD_ID, \"to\": NEW_ID}, and a move that kept its id, as narrowing or widening a " \
                       "passage, as {\"from\": ID, \"to\": ID}; if a fix changed a member's role, check, name or " \
                       "reason, list the member's id in that fixed disposition's changed_map_entries; if a fix " \
                       "changed the principle's description, list `#{DESCRIPTION}` in that fixed disposition's " \
                       "changed_map_entries. If a fix removed a member with remove-member, list its original id in " \
                       "that fixed disposition's removed_members. In git, a member you added with add-member needs " \
                       "no declaration, as long as nothing else changed.".freeze #: String

      # The answer's moved_members and each disposition's changed_map_entries and removed_members.
      #: (untyped) -> DeclaredMapChanges
      def self.declared_in(response)
        new(MemberMoves.new(response["moved_members"]), response["dispositions"])
      end

      #: (MemberMoves, untyped) -> void
      def initialize(moves, dispositions)
        @moves = moves
        claims = claimed(dispositions)
        @entries = ClaimedMapEntries.new(claims - [DESCRIPTION]) #: ClaimedMapEntries
        @description = claims.include?(DESCRIPTION) #: bool
        @removals = DeclaredMemberRemovals.new(dispositions) #: DeclaredMemberRemovals
        freeze
      end

      #: () -> bool
      def empty?
        @moves.empty? && @entries.empty? && @removals.empty? && !@description
      end

      # The base commit, to read there the map the audit began from, or nil when nothing is declared and current is
      # still at map_version, the version the audit began from. Outside git, a map that changed is refused, as are
      # declared changes, since there is no base map to check them against.
      #: (String?, Principle, map_version: String, map_file: String) -> String?
      def base_to_read(base, current, map_version:, map_file:)
        return check_in_git(base, principle_id: current.id) unless empty?
        return if current.version == map_version
        return base if base

        raise stale_map(current.id, map_file)
      end

      # Refuses declared changes outside git, where there is no base map to check them against.
      #: (String?, principle_id: String) -> String
      def check_in_git(base, principle_id:)
        return @moves.check_in_git(base, principle_id: principle_id) unless @moves.empty?
        return base if base

        raise Error.new("map_entries_need_git",
                        "Declared role/check changes and member removals need git, to read the map " \
                        "#{principle_id} began from",
                        "Outside git, defer the finding, commit nothing, and start a fresh audit: " \
                        "#{Error::EXECUTABLE} start-audit #{principle_id}")
      end

      # Refuses unless base is the map the audit began from and current is base with exactly the declared
      # members removed or moved, the claimed members' role and check changed, and any members added (T69).
      #: (Principle, Principle, map_version: String, map_file: String) -> void
      def check(base, current, map_version:, map_file:)
        raise unexplained(current.id, map_file) unless base.version == map_version

        @removals.check_conflicts(@moves, @entries.ids)
        raise unexplained(current.id, map_file) unless reconstructed(base, current).version == current.version

        @removals.check_endpoint(current)
      end

      # Each claimed member's role and check, as was and now, where they differ between the base map with the
      # declared moves applied, which check compares, and current. The block gives [base, current], and is
      # called only when a fix claims an entry, so nothing else reads the base map.
      #: () { () -> [Principle, Principle] } -> Array[Hash[String, untyped]]
      def entry_changes(&)
        return [] if @entries.empty?

        base, current = yield
        @entries.changes(@moves.applied(base, current), current)
      end

      # The map file, when the correction moved a member in it, even under its own id, a fix changed a
      # member's role, check, name or reason in it, or added/removed members in it, so the agent commits it too.
      #: (String, ?added: Array[String]) -> Array[String]
      def files_to_commit(map_file, added: [])
        empty? && added.empty? ? [] : [map_file]
      end

      private

      # Replay removals, then moves and role, check, name and reason changes, then members added during the correction.
      #: (Principle, Principle) -> Principle
      def reconstructed(base, current)
        retained = @removals.applied(base, current)
        expected = @entries.replayed_onto(@moves.applied(retained, current), current)
        with_added(described(expected, current), current)
      end

      # expected with current's description when a fix declared it changed it, refused when it is as it was.
      #: (Principle, Principle) -> Principle
      def described(expected, current)
        return expected unless @description
        return expected.describing(current.description) unless expected.description == current.description

        raise Error.new("claimed_change_missing", "The description of #{current.id} did not change during this audit",
                        "Remove description from changed_map_entries.")
      end

      # expected with each member of current whose id it lacks added, as add-member adds it.
      #: (Principle, Principle) -> Principle
      def with_added(expected, current)
        added = current.members.ids - expected.members.ids
        added.reduce(expected) { |map, id| map.adding(current.member(id)) }
      end

      #: (untyped) -> Array[String]
      def claimed(dispositions)
        Array(dispositions).flat_map { |each| each.is_a?(Hash) ? Array(each["changed_map_entries"]) : [] }.uniq
      end

      #: (String, String) -> Error
      def unexplained(principle_id, map_file)
        @moves.empty? ? stale_map(principle_id, map_file) : @moves.undeclared(principle_id, map_file)
      end

      #: (String, String) -> Error
      def stale_map(principle_id, map_file)
        Error.new("stale_map", "The map of #{principle_id} changed during this audit",
                  "#{HOW_TO_DECLARE}\n#{MemberMoves.assessment_in_its_place(principle_id)}",
                  map_file)
      end
    end
  end
end
