# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "../prose_list"
require_relative "refusal_beside_outdated_files"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The maps list-member-problems cannot read because a later copy wrote them. They are whole, and only an update of
    # this copy clears them, so none is listed with the broken members, whose repairs move or remove a member.
    class NewerMaps
      # The state of such a map's entry, which MemberState::BROKEN leaves out.
      STATE = "newer_map" #: String

      # error, which refused a map, as the fields its entry is listed with, its state among them.
      #: (Error) -> Hash[String, untyped]
      def self.entry_of(error)
        error.payload.merge("state" => error.is_a?(OutdatedCopyError) ? STATE : "unreadable_map")
      end

      # The state of the map error refused, where a later copy wrote it, as list-principles marks its row; else nothing.
      #: (Error) -> Hash[String, String]
      def self.marker(error) = error.is_a?(OutdatedCopyError) ? { "state" => STATE } : {}

      # Those among rows, every map of this project as list-principles lists it.
      #: (Array[Hash[String, untyped]]) -> NewerMaps
      def self.among_rows(rows)
        new(rows.select { it["state"] == STATE }.map { it.fetch("id") }, total: rows.size)
      end

      # Those among maps, every map of this project.
      #: (Array[MemberProblems]) -> NewerMaps
      def self.among(maps) = new((maps - readable(maps)).map(&:principle_id), total: maps.size)

      # The rest of maps, which no later copy wrote. A refused map is one entry, whatever it holds, so no broken member
      # is dropped with it.
      #: (Array[MemberProblems]) -> Array[MemberProblems]
      def self.readable(maps) = maps.reject { |map| map.entries.any? { it["state"] == STATE } }

      # ids are the newer maps' principles, of the total this project maps.
      #: (Array[String], total: Integer) -> void
      def initialize(ids, total:)
        @ids = ids
        @total = total
        freeze
      end

      #: () -> bool
      def none? = @ids.empty?

      # What to refuse with, given the refusal of broken members, or nil where none is broken: that refusal beside these
      # maps', these maps' alone, or nil when nothing is wrong. changed is the principles of the other maps with a
      # changed member, which these maps' refusal then says how to list, since it lists none itself.
      #: (Error?, changed: Array[String]) -> Error?
      def refused_after(broken, changed:)
        alone = refusal or return broken
        return RefusalBesideOutdatedFiles.new(broken, refusal_beside_broken) if broken

        changed.empty? ? alone : RefusalBesideOutdatedFiles.new(listing(changed, alone), alone)
      end

      # The refusal when nothing else is wrong, which names the maps in its message and counts them in its repair; nil
      # when there is no such map.
      #: () -> OutdatedCopyError?
      def refusal
        return if @ids.empty?

        outdated("#{counted(every: "all")} #{one? ? "is" : "are"} in a newer format than this copy of principles " \
                 "reads: #{@ids.join(", ")}", "read #{counted(every: "any")}")
      end

      private

      # alone, these maps' refusal, with the command that lists each of changed as its repair.
      #: (Array[String], OutdatedCopyError) -> Error
      def listing(changed, alone)
        one = changed.one?
        Error.new("newer_format", alone.message,
                  "Members changed under #{ProseList.new(changed)}, whose map#{"s" unless one} this copy can read. " \
                  "To list them, run#{" for each" unless one}:\n" \
                  "#{Error::EXECUTABLE} list-member-problems #{one ? changed.first : "ID"} --short")
      end

      # The refusal that follows broken members' own, which names the maps in its repair, since that is all it adds.
      #: () -> OutdatedCopyError
      def refusal_beside_broken
        outdated("Newer maps", "read the map#{"s" unless one?} #{ProseList.new(@ids)}")
      end

      #: () -> bool
      def one? = @ids.one?

      # How many of this project's maps they are, every saying it of all of them.
      #: (every: String) -> String
      def counted(every:)
        return "#{@ids.size} of this project's #{@total} maps" if @ids.size < @total

        one? ? "this project's only map" : "#{every} of this project's #{@total} maps"
      end

      #: (String, String) -> OutdatedCopyError
      def outdated(message, too_old_to)
        them = one? ? "Leave the map as it is: it is" : "Leave the maps as they are: they are"
        OutdatedCopyError.new("newer_format", "#{message[0]&.upcase}#{message[1..]}",
                              "Update the installed principles plugin or gem, then run the command again. #{them} " \
                              "not broken.", OutdatedCopyError::Undone.new(too_old_to, several: !one?))
      end
    end
  end
end
