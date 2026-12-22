# typed: strict
# frozen_string_literal: true

require_relative "invocation"
require_relative "map_result"
require_relative "prompts"
require_relative "visible_text"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # The principle in this project that a package is ported into: one mapped here already, which the agent chooses by
    # reading what each says, or a new one under the package's id; and the commands that map a place in it.
    class PrincipleToPortInto
      # What a command holds for the agent to fill while the choice is its own.
      CHOSEN = "ID" #: String

      # The placeholders add-source leaves for the agent to fill.
      ADD_SOURCE_USAGE = "[--placed KIND=MEMBER]... [--left-out \"KIND: REASON\"]... " \
                         "[--not-covered \"PATH: REASON\"]..." #: String

      # package is principle.json's fields; mapped is each principle here, its id with its description, or with the
      # refusal of a map that cannot be read; place is which the package goes into, as Models::PrinciplePackage says;
      # folder is the package's, by its whole path.
      #: (Hash[String, untyped], invocation: Invocation, folder: String, mapped: Array[Hash[String, untyped]],
      #|  place: String) -> void
      def initialize(package, invocation:, folder:, mapped:, place:)
        @package = package
        @folder = folder
        @invocation = invocation
        @mapped = mapped
        @place = place
        freeze
      end

      # Each principle mapped here and which to port into, a paragraph each.
      #: () -> Array[String]
      def choice
        mapped = "Mapped here: #{@mapped.size}.\n#{@mapped.map { listed(it) }.join("\n")}"
        case @place
        when "new" then [Prompts.text("port-a-principle/nothing-is-mapped-here-yet", package_id:)]
        when "its_id_is_mapped"
          [mapped, Prompts.text("port-a-principle/its-id-is-mapped-here-already", package_id:)]
        else [mapped, Prompts.text("port-a-principle/extend-one-mapped-here-or-map-a-new-one", package_id:)]
        end
      end

      # The commands that map each place, after the one that creates a principle for them.
      #: () -> Array[String]
      def map_commands
        checked = @package.fetch("kinds").any? { it.key?("checked_by") }
        ["#{creating}:\n#{create_command}",
         "Each place:\n#{@invocation.in_project("add-member", id, usage: MapResult::ADD_MEMBER_USAGE)}",
         *(Prompts.text("port-a-principle/name-the-command-that-enforces-a-kind") if checked)]
      end

      #: () -> String
      def source_command = @invocation.in_project("add-source", id, @folder, usage: ADD_SOURCE_USAGE)

      #: () -> String
      def member_ids_command = @invocation.in_project("show-principle", id, options: ["--lines"])

      #: () -> String
      def audit_command = @invocation.full_audit(id)

      private

      #: () -> String
      def package_id = @package.fetch("id")

      # The id the commands name: the package's where only it can be meant, else a placeholder.
      #: () -> String
      def id = @place == "agent_chooses" ? CHOSEN : package_id

      # When create-principle is run.
      #: () -> String
      def creating
        case @place
        when "new" then "First, once"
        when "its_id_is_mapped" then "Only for a different principle, once, with your own id as ID"
        else "Only for a new principle, once"
        end
      end

      # The package's id is refused where it is mapped already.
      #: () -> String
      def create_command
        new_id = @place == "its_id_is_mapped" ? CHOSEN : package_id
        @invocation.in_project("create-principle", new_id, options: ["--description", @package.fetch("description")])
      end

      #: (Hash[String, untyped]) -> String
      def listed(principle)
        refusal = principle["refusal"]
        said = refusal ? "its map cannot be read (#{refusal.fetch("code")})" : principle.fetch("description")
        VisibleText.on_one_line("- #{principle.fetch("id")}: #{said}").to_s
      end
    end
  end
end
