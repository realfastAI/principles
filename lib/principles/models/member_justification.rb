# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "../prose_list"
require_relative "member"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # What justifies a new member's place in its principle: a name stating its intent and a reason its carrier puts the
    # principle in context only when its work is in hand. A principle bloats when members are added at will, so a new
    # member needs both.
    class MemberJustification
      # The options that justify a member, as the agent types them.
      OPTIONS = %w[--name --reason].freeze #: Array[String]

      # The map format a member needs once it holds either.
      FORMAT = OPTIONS.map { Member::FIELD_FORMATS.fetch(it.delete_prefix("--")) }.max || 1 #: Integer

      # One a reason may follow: what it says, ending in what would show it false.
      EXAMPLE = "--name \"Name things for their purpose\" --reason \"CLAUDE.md loads in every session, and naming is " \
                "in hand in every session; false if no turn opening holds it in a reminder, or only " \
                "seen_only_as_read lists it\""

      # given is the name and reason the agent gave, by field, each absent when not given.
      #: (Hash[String, untyped]) -> void
      def initialize(given)
        @given = given
        freeze
      end

      # Refuses unless both a name and a reason are given, naming those missing; one left as its placeholder in a
      # printed command, NAME or REASON, is missing.
      #: () -> void
      def check
        missing = OPTIONS.reject { |option| given?(option.delete_prefix("--")) }
        return if missing.empty?

        raise Error.new("unjustified_member",
                        "A new member needs --name and --reason; #{ProseList.new(missing)} " \
                        "#{missing.one? ? "is" : "are"} missing",
                        "Give --name, a short name stating what the member makes the agent do, and --reason, why " \
                        "its carrier and place put the principle in context when its work is in hand and keep it " \
                        "out otherwise, ending in the observation that would show it false, by host channel or " \
                        "seen_only_as_read. For example: #{EXAMPLE}")
      end

      private

      # Whether field was given as more than the placeholder a printed command leaves for it, NAME or REASON.
      #: (String) -> bool
      def given?(field) = !@given[field].nil? && @given[field] != field.upcase
    end
  end
end
