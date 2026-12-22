# typed: strict
# frozen_string_literal: true

require_relative "printed_principle"
require_relative "prompts"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # add-source's result: the source recorded and the question of what else the port did not cover.
    class SourceRecorded
      # every_session has a row for each kind placed whose members hold bytes every session loads, or may, or whose
      # package says what it costs, as Models::PlacedBytes gives them.
      #: (PrintedPrinciple, package_id: String, source: Hash[String, untyped],
      #|  every_session: Array[Hash[String, untyped]]) -> void
      def initialize(principle, package_id:, source:, every_session:)
        @principle = principle
        @package_id = package_id
        @source = source
        @every_session = every_session
        freeze
      end

      #: () -> Hash[String, untyped]
      def to_h
        { "status" => "question", "principle_id" => @principle.id, "map_file" => @principle.file,
          "package" => @package_id, "source" => @source,
          **(@every_session.empty? ? {} : { "every_session" => @every_session }),
          "question" => Prompts.text("port-a-principle/say-what-this-port-did-not-cover", map_file: @principle.file) }
      end
    end
  end
end
