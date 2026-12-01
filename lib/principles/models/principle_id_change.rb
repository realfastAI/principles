# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "mapped_principles"
require_relative "audit_records"
require_relative "meta_principle"
require_relative "principle"
require_relative "audit_record"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # A principle's id changing from one to another: its map moves to the new id, saying the same. Prose, tickets and
    # history that name the old id are left alone.
    class PrincipleIdChange
      #: (MappedPrinciples, AuditRecords, from: String, to: String) -> void
      def initialize(principles, records, from:, to:)
        @principles = principles
        @records = records
        @from = from
        @to = to
        freeze
      end

      # Moves the map, and its audit record when it has one, once every check passes, writing every new file before
      # removing any old one, and gives the files it wrote and those it removed.
      #: () -> { wrote: Array[String], removed: Array[String] }
      def apply
        map = @principles.find(@from)
        record = @records.find(@from)
        refuse(record)
        wrote = [@principles.save(renamed(map))]
        wrote << @records.save(AuditRecord.new(record.to_h.merge("principle_id" => @to))) if record
        removed = [@principles.remove(map)]
        removed << @records.remove(@from) if record
        { wrote: wrote, removed: removed }
      end

      private

      # map under the new id, saying the same, with the id it leaves added to the ids it had before.
      #: (Principle) -> Principle
      def renamed(map)
        Principle.new(@to, map.to_h.merge("former_ids" => [*map.former_ids, @from]))
      end

      # Refuses renaming the meta-principle, a new id a new map could not take, a new id whose audit record would be
      # overwritten, and a principle whose audit is open, its correction not yet submitted.
      #: (AuditRecord?) -> void
      def refuse(record)
        MetaPrinciple.refuse_rename(@from, @to)
        @principles.new_id.refuse(@to)
        refuse_overwrite
        return unless record&.open?

        raise Error.new("audit_open", "#{@from}'s audit is open: its correction is not submitted yet",
                        "Finish the audit, then rename it: #{Error::EXECUTABLE} show-open-correction #{@from}",
                        @records.file(@from))
      end

      #: () -> void
      def refuse_overwrite
        return unless @records.exist?(@to)

        raise Error.new("audit_record_exists", "#{@to} already has an audit record, which renaming would overwrite",
                        "Choose another id, or remove #{@records.file(@to)} if it is no longer wanted.",
                        @records.file(@to))
      end
    end
  end
end
