# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "answer_text"
require_relative "disposition_text_field"
require_relative "unfinished_field"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The check an answer may say a deferred finding lacks, by name, where it goes and how it is verified, which
    # list-open-findings offers as the finding's next move while it waits on no one. What it says is the agent's
    # judgement; this tool checks only that it stands where it can be offered. A null stands on any finding.
    class CheckToAdd
      # Each way it can stand where it cannot be offered: the refusal's message after its subject, and its repair.
      NOT_ONE_LINE = ["gives a check_to_add that is not one line",
                      "Name in one line the check it lacks, where it goes and how it is verified, or set " \
                      "check_to_add to null."].freeze #: [String, String]
      NOT_DEFERRED = ["gives check_to_add, but only a deferred finding has a check to add",
                      "Set check_to_add to null, or defer the finding."].freeze #: [String, String]
      WAITING = ["gives check_to_add and waits_on, but a finding that waits on someone has no check to add yet",
                 "Set waits_on to null to add the check now, or check_to_add to null while it waits."]
                .freeze #: [String, String]

      # line is what the answer gave, action the finding's action once the answer is applied, and waits_on what the
      # answer says it waits on, if anyone.
      #: (untyped, action: String?, waits_on: untyped) -> void
      def initialize(line, action:, waits_on:)
        @line = line
        @action = action
        @waits_on = waits_on
        freeze
      end

      # Refuses it, with code and naming subject, unless it is null, or one line on a deferral that waits on no one.
      #: (code: String, subject: String) -> void
      def check(code:, subject:)
        message, repair = fault || return
        raise Error.new(code, "#{subject} #{message}", repair)
      end

      # The line left as sample, the answer guide's for this action, which illustrates the check without naming
      # one, as unfinished at place; nil when it is not. It is one line, so check would keep it.
      #: (untyped, AnswerPlace) -> UnfinishedField?
      def left_as(sample, place)
        return unless sample && @line == sample

        UnfinishedField.new(place, "check_to_add", problem: DispositionTextField::SAMPLE_UNCHANGED,
                                                   repair: NOT_ONE_LINE.last)
      end

      private

      # How it stands where it cannot be offered, or nil when it can, or is null.
      #: () -> [String, String]?
      def fault
        return if @line.nil?
        return NOT_ONE_LINE unless AnswerText.new(@line).one_line?
        return NOT_DEFERRED unless @action == "deferred"

        WAITING unless @waits_on.nil?
      end
    end
  end
end
