# typed: strict
# frozen_string_literal: true

require_relative "files_too_new"
require_relative "record_waiting_on_an_upgrade"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # The principles whose audit records a later copy wrote, so their audits wait on an upgrade, each record's fact said
    # once and how to update once for all of them, since one update lets this copy handle every one.
    class RecordsWaitingOnAnUpgrade
      #: Array[RecordWaitingOnAnUpgrade]
      attr_reader :records

      # How to update so this copy can handle every record.
      #: String
      attr_reader :update

      #: (Array[RecordWaitingOnAnUpgrade], update: String) -> void
      def initialize(records, update:)
        @records = records
        @update = update
        freeze
      end

      # None, so there is nothing to update for.
      NONE = new([], update: "") #: RecordsWaitingOnAnUpgrade

      #: () -> bool
      def empty? = @records.empty?

      # The principles' ids.
      #: () -> Array[String]
      def principles = @records.map(&:principle)

      # What this copy is too old to do with them, naming the one principle or counting several, and the release the
      # newest record needs; nil when there are none.
      #: () -> FilesTooNew?
      def too_new
        release = @records.max_by(&:format)&.first_release or return
        return FilesTooNew.new("audit #{principles.first}, whose record needs #{release} or later", several: false) if
          @records.one?

        FilesTooNew.new("audit #{@records.size} principles, whose records need #{release} or later", several: true)
      end

      # Each record as list-member-problems lists it under records_waiting_on_an_upgrade.
      #: () -> Array[Hash[String, untyped]]
      def to_a = @records.map(&:to_h)

      # A line for each record, then how to update, which ends the line of a record alone.
      #: () -> Array[String]
      def lines
        facts = @records.map(&:to_s)
        facts.size > 1 ? [*facts, @update] : facts.map { "#{it} #{@update}" }
      end

      # As show-audit prints one record's wait beside the record; nothing when none waits.
      #: () -> Hash[String, String]
      def beside = empty? ? {} : { "record_waiting_on_an_upgrade" => lines.join("\n") }
    end
  end
end
