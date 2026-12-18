# typed: strict
# frozen_string_literal: true

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # One line in a full audit's index, where submitting an answer may raise the principle's audit record to a format
    # earlier releases cannot rewrite or audit, so the agent knows before it answers that submit-answer will ask first,
    # and which route avoids that, and once it has judged and its answer would raise the record, asks its user about
    # teammates' copies, or, where nobody can answer, knows not to raise it. A record no answer could raise that far
    # prints nothing.
    class RecordFormatWithinReach
      # How the line names each field that raises the record, by its path in the record.
      BY = { "resolved_prior_findings" => "resolving a prior finding",
             "findings.check_to_add" => "a check_to_add" }.freeze #: Hash[String, String]

      # reach is each field's path with the format it needs; release is the first to read the lowest of them;
      # keepable is whether --keep-format keeps the record from the raise resolving a prior finding makes.
      #: (String, from: Integer, reach: Hash[String, Integer], release: String?, keepable: bool) -> void
      def initialize(id, from:, reach:, release:, keepable:)
        @id = id
        @from = from
        @reach = reach
        @release = release
        @keepable = keepable
        freeze
      end

      #: () -> Hash[String, String]
      def to_h
        return {} if @reach.empty?

        raises = @reach.map { |path, format| "to #{format} by #{BY.fetch(path)}" }.join(", or ")
        { "submit_may_raise_format" => "Submitting may raise #{@id}'s audit record from format #{@from} #{raises}, " \
                                       "which principles before #{@release} cannot rewrite or audit; submit-answer " \
                                       "then asks for --raise-format#{keep_route}. Once you have judged, if your " \
                                       "answer does that and others use principles here, ask your user whether " \
                                       "everyone is on #{@release} or later; if nobody can answer, do not raise " \
                                       "it: submit-answer's refusal says how to finish." }
      end

      private

      # The other route a raise by resolving alone has, where it has one, and its cost, worded as submit-answer's help
      # words them.
      #: () -> String
      def keep_route
        return "" unless @keepable

        "; where only resolving raises it, --keep-format instead writes the lowest format the record needs, " \
          "dropping resolved findings' history, so later audits will not show their fixes"
      end
    end
  end
end
