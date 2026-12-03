# typed: strict
# frozen_string_literal: true

require_relative "member_loads"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # When an added member's file reaches the agent's context, as add-member shows it, and what that costs. It is
    # kept apart from MemberLoads#to_h, so the loads an audit record keeps, and what each assessment was judged on,
    # stay as they were.
    class AddedMemberLoads
      #: (MemberLoads) -> void
      def initialize(loads)
        @loads = loads
        freeze
      end

      # When Claude Code loads the file, as MemberLoads#claude_code says. A file no host loads is not loaded either
      # when something runs it or reads it as it runs, as CarrierKind#run_by names, and so costs no context by
      # itself; any other the agent reads on demand, costing its size each time it is read.
      #: () -> Hash[String, untyped]
      def to_h
        found = @loads.claude_code
        return found if @loads.carried?

        run_by = @loads.carrier_kind.run_by
        run_by ? { "when" => "not_loaded", "run_by" => run_by } : found.merge(@loads.size, @loads.member_size)
      end
    end
  end
end
