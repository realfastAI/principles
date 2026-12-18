# typed: strict
# frozen_string_literal: true

module Principles
  module Models
    # The routes a write has while it would raise an audit record past what an older copy reads, by the agent's
    # situation, as RecordFormatRaise's refusal and every line that warns of the raise give them, since nothing here
    # shows which version anyone else runs (050).
    class FormatRaiseRoutes
      # from is the format older copies read the record at, and read_from the oldest release that reads it once
      # raised; kept is the record's fields as --keep-format writes them, and left_out what it leaves out of them.
      #: (from: Integer, read_from: String, left_out: LeftOutToKeepFormat, kept: Hash[String, untyped]) -> void
      def initialize(from:, read_from:, left_out:, kept:)
        @from = from
        @read_from = read_from
        @left_out = left_out
        @kept = kept
        freeze
      end

      # Agreeing with --raise-format where nobody is locked out; asking where others use principles and the user can
      # answer; and, where nobody can answer, the first route that keeps the format every copy reads, said first in
      # the report. raising says how the agent gives the answer with --raise-format, and other how it gives it the
      # other way.
      #: (raising: String, other: String) -> String
      def by_situation(raising:, other:)
        "Nothing here shows which version anyone else runs. If nobody else uses principles on this project, or your " \
          "user says everyone is on #{@read_from} or later, #{raising}. If others use it and your user can " \
          "answer, ask them first, recommending the raise. If nobody can answer now, or you are a subagent, " \
          "#{keeping_the_format(other)} Then open your report with what that left out, and ask there whether to " \
          "raise this record's format, so that later audits can keep what this one leaves out."
      end

      private

      # What to do where nobody can agree to the raise: the first route that keeps it at a format every copy reads,
      # with that format, of giving the answer the other way, as other says, with --keep-format, setting each
      # check_to_add to null, or both, which leaves out every field that raises a record. A route through
      # --keep-format ends on its cost: later audits do not show the fixes it closes without history.
      #: (String) -> String
      def keeping_the_format(other)
        routes = routes_keeping_format(other)
        route, fields = routes.find { still_read?(_2) } || routes.to_a.fetch(-1)
        "#{route}, which leaves the record at format #{format_of(fields)}#{"; #{@left_out.cost}" if @left_out.cost}."
      end

      #: (Hash[String, untyped]) -> Integer
      def format_of(fields) = RecordFormatRaise.held(fields)

      # Whether every copy that read the record reads fields once written.
      #: (Hash[String, untyped]) -> bool
      def still_read?(fields) = !RecordFormatRaise.locks_out_between?(@from, format_of(fields))

      # Each route that may keep the record's format, in the order keeping_the_format tries them, with the fields it
      # writes: setting each check_to_add the answer gives to null where --keep-format leaves nothing out; otherwise
      # --keep-format, as other says to give the answer, naming what it leaves out, alone or with each check set to
      # null, which alone would leave what the flag leaves out, and the raise.
      #: (String) -> Hash[String, Hash[String, untyped]]
      def routes_keeping_format(other)
        null = "set each check_to_add to null"
        return { null => without_checks(@kept) } if @left_out.none?

        keep = "#{other} with --keep-format, #{@left_out.leaving}"
        { keep => @kept, "#{keep}, and #{null}" => without_checks(@kept) }
      end

      # fields with each finding's check_to_add left out.
      #: (Hash[String, untyped]) -> Hash[String, untyped]
      def without_checks(fields)
        findings = fields["findings"]
        return fields unless findings.is_a?(Array)

        fields.merge("findings" => findings.map { it.is_a?(Hash) ? it.except("check_to_add") : it })
      end
    end
  end
end
