# typed: strict
# frozen_string_literal: true

require_relative "invocation"
require_relative "principle_to_port_into"
require_relative "problem_lines"
require_relative "prompts"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # The page an agent reads to port a principle's package into this project: every step, with the commands as this
    # version takes them. The package's text is its publisher's, so the page says so before any of it.
    class PortStepsPage
      # What each field of a kind of place is printed under, in order.
      KIND_LABELS = { "must" => "Must", "because" => "Because", "met_when" => "Met when", "find_by" => "Search for",
                      "example" => "Its publisher's example", "cost" => "Cost",
                      "checked_by" => "Needs a command that enforces it" }.freeze #: Hash[String, String]

      # package is principle.json's fields, in its schema's shape, whose strings are each one line; mapped is each
      # principle here and place which of them it goes into, as PrincipleToPortInto takes them, with folder, the whole
      # path of the package's.
      #: (Hash[String, untyped], invocation: Invocation, folder: String, mapped: Array[Hash[String, untyped]],
      #|  place: String) -> void
      def initialize(package, invocation:, folder:, mapped:, place:)
        @package = package
        @invocation = invocation
        @into = PrincipleToPortInto.new(package, invocation:, folder:, mapped:, place:) #: PrincipleToPortInto
        freeze
      end

      # The page as show-port-steps prints it.
      #: () -> Lines
      def printed = Lines.new(stdout: "#{[*principle, *steps].join("\n\n")}\n", stderr: "", status: 0)

      private

      # Each step under its number, in the order they are done.
      #: () -> Array[String]
      def steps
        { "Extend a principle, or map a new one" => @into.choice,
          "Find the places" => [*places, Prompts.text("port-a-principle/look-for-places-and-say-where-you-did-not")],
          "Write each place" => [Prompts.text("port-a-principle/write-each-place")],
          "Map each place" => [*@into.map_commands, Prompts.text("port-a-principle/map-each-place"),
                               "How a reason ends: #{@invocation.executable} add-member --help"],
          "Record the source, and what you left out" =>
            [@into.source_command, Prompts.text("port-a-principle/account-for-each-kind"),
             "Each member's id: #{@into.member_ids_command}"],
          "Check it, and what your edits touched" => checks }
          .flat_map.with_index(1) { |(title, paragraphs), number| ["## #{number}. #{title}", *paragraphs] }
      end

      #: () -> Array[String]
      def checks
        [Prompts.text("port-a-principle/check-what-your-edits-touched"),
         @invocation.in_project("list-member-problems", options: ["--short"]),
         Prompts.text("port-a-principle/audit-the-principle"), @into.audit_command]
      end

      # What the principle is and whose, a paragraph each.
      #: () -> Array[String]
      def principle
        id, version, publisher, license = @package.values_at("id", "version", "publisher", "license")
        activation, needs = @package.values_at("activation", "needs")
        ["# Port \"#{id}\", version #{version}, from #{publisher} (#{license})",
         Prompts.text("port-a-principle/the-package-is-its-publishers-text"),
         "The principle: #{@package.fetch("description")}", "Why its publisher keeps it: #{@package.fetch("why")}",
         *("Its work is in hand when: #{activation}" if activation),
         *("It relies on these principles, which this tool does not fetch: #{needs.join(", ")}." if needs)]
      end

      # Each kind of place, then the publisher's cases of what is one.
      #: () -> Array[String]
      def places
        kinds = @package.fetch("kinds")
        boundaries = @package.fetch("boundaries").map { "- #{it}" }
        carry = kinds.one? ? "1 kind of place carries" : "#{kinds.size} kinds of place carry"
        ["#{carry} it. This project may have several of a kind, or none.",
         *kinds.map { kind(it) },
         *(["What is not a place, and what is:", *boundaries].join("\n") unless boundaries.empty?)]
      end

      #: (Hash[String, untyped]) -> String
      def kind(fields)
        said = KIND_LABELS.filter_map { |field, label| "  #{label}: #{shown(fields, field)}" if fields.key?(field) }
        ["#{fields.fetch("id")}: #{fields.fetch("name")}", *said].join("\n")
      end

      #: (Hash[String, untyped], String) -> String
      def shown(fields, field)
        value = fields.fetch(field)
        case field
        when "find_by" then value.join(", ")
        when "cost" then Prompts.text("port-a-principle/weigh-what-every-session-pays", bytes: value.to_s)
        else value
        end
      end
    end
  end
end
