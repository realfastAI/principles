# typed: strict
# frozen_string_literal: true

require_relative "../error"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The refusal of a shape no call in the window was counted under, since an empty list read as a cost that had
    # stopped where the shape was mistyped (061). Its repair names the kinds counted, and the lines printed of them,
    # that hold what was given, then the commands whose lines --calls takes.
    class NoSuchCost
      # The most kinds and lines the repair names.
      NAMED = 5 #: Integer

      # counted are the shapes counted in the window and the lines printed of them, in the order to name them; since is
      # the start it was given, or nil for none.
      #: (String, counted: Array[String], ?since: String?) -> void
      def initialize(shape, counted:, since: nil)
        @shape = shape
        @counted = counted
        @window = since ? ["--since", since] : [] #: Array[String]
        freeze
      end

      #: () -> Error
      def refusal
        kinds = holding.to_h { ["To list #{it}", ["--calls", it, *@window]] }
        commands = kinds.merge(listings).map do |purpose, options|
          Error::RepairCommand.new(purpose:, command: "list-recurring-costs", values: [], options:)
        end
        Error.new("no_such_cost", "#{@shape.inspect} names no cost counted in the window.", "").ending_with(commands)
      end

      private

      # What each form of the command that prints a line --calls takes shows, and the options asking for it: the costs
      # that recurred take no --since.
      #: () -> Hash[String, Array[String]]
      def listings
        { "To see each cost that recurred" => [],
          "To see the refusals met most, and how to list every one" => ["--refusals-per-audit", "--short", *@window] }
      end

      # The first of those counted that hold the shape given, such as a refusal's whole kind for its code.
      #: () -> Array[String]
      def holding = @shape.strip.empty? ? [] : @counted.select { it.include?(@shape) }.first(NAMED)
    end
  end
end
