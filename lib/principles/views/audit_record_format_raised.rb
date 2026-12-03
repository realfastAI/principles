# typed: strict
# frozen_string_literal: true

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # One line, where a completed audit raised its record to a format releases of principles before release refuse to
    # rewrite or audit, so the agent knows before committing it that those copies will wait on an upgrade. A record
    # left at its format prints nothing.
    class AuditRecordFormatRaised
      # What a release before the one that first wrote a record's format does with it, the views' one owner of that
      # wording for every line about a record's raise: every release before 0.1.7 rewrites up to format 4, and 0.1.6,
      # run on format 5 and 6 records on 2026-12-02, refuses start-audit on them, while show-audit, list-open-findings
      # and show-principle still show them; earlier releases were not run.
      # Models::RecordFormatRaise::OLDER_RELEASES words its refusal the same, as a spec checks.
      OLDER_RELEASES = "rewrite it or start an audit on it, though 0.1.6 still shows it with show-audit, " \
                       "list-open-findings and show-principle" #: String

      #: (String, from: Integer, to: Integer, release: String?) -> void
      def initialize(id, from:, to:, release:)
        @id = id
        @from = from
        @to = to
        @release = release
        freeze
      end

      #: () -> Hash[String, String]
      def to_h
        return {} unless @release

        { "format_raised" => "This raised #{@id}'s audit record from format #{@from} to #{@to}; principles before " \
                             "#{@release} can no longer #{OLDER_RELEASES}." }
      end
    end
  end
end
