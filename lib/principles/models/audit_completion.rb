# typed: strict
# frozen_string_literal: true

require "time"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # One completed audit, as a version of its principle's record states it: when it completed and the commit it began
    # from, which together tell it from every other audit, so the many commits that keep one record count it once.
    class AuditCompletion
      #: Time
      attr_reader :at
      #: String?
      attr_reader :base_commit

      # The completion a record's fields state, or nil when they state an open audit or no time that can be read.
      #: (Hash[String, untyped]) -> AuditCompletion?
      def self.in(fields)
        return unless fields["status"] == "completed"

        new(Time.iso8601(fields["audited_at"].to_s), fields["base_commit"])
      rescue ArgumentError
        nil
      end

      #: (Time, String?) -> void
      def initialize(at, base_commit)
        @at = at
        @base_commit = base_commit
        freeze
      end

      #: (Time) -> bool
      def since?(time) = @at >= time

      # What tells this audit from every other: when it completed and the commit it began from.
      #: () -> [Time, String?]
      def identity = [@at, @base_commit]
    end
  end
end
