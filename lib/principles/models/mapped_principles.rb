# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "../data/map_files"
require_relative "principle"
require_relative "meta_principle"
require_relative "unknown_principle"
require_relative "project_history"
require_relative "new_principle_id"
require_relative "former_principle_ids"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Every principle the project maps, each loaded and saved as its map through Data::MapFiles.
    class MappedPrinciples
      #: (Data::MapFiles, ProjectHistory) -> void
      def initialize(files, history)
        @files = files
        @history = history
      end

      #: () -> Array[String]
      def ids
        @files.ids
      end

      # The mapped rules a survey compares with its candidate principles, without audit or freshness reads; each map it
      # cannot read with its refusal, as the block words it for the copy running.
      #: () { (Error) -> Error } -> Array[Hash[String, untyped]]
      def descriptions(&)
        ids.map do |id|
          find(id).description_with_id
        rescue Error => e
          { "id" => id, "refusal" => yield(e).payload }
        end
      end

      # The id of map id, or of every map when id is nil; an id no map has is refused, as find refuses it.
      #: (String?) -> Array[String]
      def ids_of(id)
        return ids unless id

        find(id)
        [id]
      end

      # Every path a map this tool can read names, once each; a map it cannot read names none, so one broken map
      # still leaves the others' files known.
      #: () -> Array[String]
      def readable_paths
        ids.flat_map do |id|
          find(id).members.paths
        rescue Error
          []
        end.uniq
      end

      # Whether a map named id exists, whatever it holds.
      #: (String) -> bool
      def mapped?(id) = @files.exist?(id)

      # Whether principles is set up: the meta-principle's map names a keeping place, a member of any kind. That says
      # a place is named, not that the principle is held, which its audit finds. A map this version cannot read, in a
      # newer format, unparseable or invalid, counts, since it may well have members, so no read refuses over it.
      #: () -> bool
      def set_up?
        return false unless mapped?(MetaPrinciple::ID)

        begin
          !find(MetaPrinciple::ID).unstarted?
        rescue Error
          true
        end
      end

      # Refuses the first of several ids given with --member that no map has: a second value after --member is read as
      # an id, so its repair says how to name another member too.
      #: (Array[String]) -> void
      def refuse_unknown_beside_members(given)
        id = (given - ids).first or return
        FormerPrincipleIds.new(@files).refuse(id)
        raise UnknownPrinciple.new(id).refusal_beside_members
      end

      # The map named id, refused when there is none; Data::MapFiles refuses one that is unparseable.
      #: (String) -> Principle
      def find(id)
        refuse_unknown(id)
        Principle.from_map(id, @files.read(id), files: @files)
      end

      # The map id as text read elsewhere holds it, such as its file at commit, the one an audit began from.
      #: (String, String, ?commit: String?) -> Principle
      def parsed(id, text, commit: nil)
        Principle.from_map(id, @files.parse(id, text, commit: commit), files: @files, commit: commit)
      end

      #: (String, String, commit: String?) -> Principle
      def parsed_history(id, text, commit:)
        Principle.from_map(id, @files.parse_history(id, text, commit: commit), files: @files, commit: commit)
      end

      # A new map for id with no members, not yet saved, refused as NewPrincipleId refuses id; only then is the
      # description asked for.
      #: (String) { () -> String } -> Principle
      def create(id, &)
        new_id.refuse(id)
        Principle.new(id, { "description" => yield, "members" => [] })
      end

      # The map a new member of principle id joins: the map named id, or, while the meta-principle has none, the map
      # it starts with, not yet saved, so that map is written only with its first member (T74). Any other id no map
      # has is refused, as find refuses it.
      #: (String) -> Principle
      def addable(id)
        return find(id) if mapped?(id) || !MetaPrinciple.id?(id)

        new_id.refuse_uncommitted_removal(id)
        Principle.new(id, MetaPrinciple.starting_fields)
      end

      # The map named id, refused when it has no members to audit.
      #: (String) -> Principle
      def auditable(id)
        map = find(id)
        return map unless map.members.empty?

        raise Error.new("map_has_no_members", "#{id} has no members to audit",
                        "Add its members: #{Error::EXECUTABLE} add-member #{id} PATH --role ROLE " \
                        "--name NAME --reason REASON", file(id))
      end

      # Writes map's file and names it, relative to the project.
      #: (Principle) -> String
      def save(map)
        @files.write(map.id, map.to_h)
        file(map.id)
      end

      # Removes only the map, after the command's audit-entry guard; no member or audit file is changed.
      #: (Principle) -> String
      def remove(map)
        @files.remove(map.id)
        file(map.id)
      end

      # The file map id is kept in, relative to the project.
      #: (String) -> String
      def file(id)
        @files.relative(id)
      end

      # Map id's file and each file holding one of its members, which a full audit judges as committed.
      #: (String, PrincipleMembers) -> Array[String]
      def audited_files(id, members) = [file(id), *members.paths]

      # The file map id was kept in under the folder's earlier name, relative to the project.
      #: (String) -> String
      def earlier_file(id)
        @files.earlier_relative(id)
      end

      # Every file map id is or was kept in, in either folder: under id, then under each id it had before a rename,
      # newest first, so a commit before a rename reads the map under the id it had then. A map that cannot be read
      # now gives its own files only.
      #: (String) -> Array[String]
      def history_files(id)
        former = begin
          find(id).former_ids
        rescue Error
          []
        end
        [id, *former.reverse].flat_map { |each| [file(each), earlier_file(each)] }
      end

      # The checks on an id a new map is about to take.
      #: () -> NewPrincipleId
      def new_id = NewPrincipleId.new(@files, @history)

      private

      # A principle no map names, with the commands that create one and list the rest. For the meta-principle's id the
      # repair leads to setup, not create-principle, which would give its map another description and no activation;
      # setup writes no map, and the add-member it prints creates it (T74).
      #: (String) -> void
      def refuse_unknown(id)
        return if mapped?(id)

        FormerPrincipleIds.new(@files).refuse(id)
        raise UnknownPrinciple.new(id).refusal
      end
    end
  end
end
