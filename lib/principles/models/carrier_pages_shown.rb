# typed: strict
# frozen_string_literal: true

require_relative "../data/carrier_page_markers"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Which carrier kinds' practices pages each context, a session's main thread or a subagent, was pointed at before
    # its first edit of that kind, kept in the temporary folder, so each kind is asked once a context and a new one
    # asks again.
    class CarrierPagesShown
      # A session or agent id safe to name a marker folder by.
      PLAIN = /\A[A-Za-z0-9_-]+\z/ #: Regexp

      #: (String) -> void
      def initialize(temp_directory)
        @markers = Data::CarrierPageMarkers.new(temp_directory) #: Data::CarrierPageMarkers
        freeze
      end

      # Whether context should be pointed at kind's page now: it has not been yet, and it is recorded as pointed now,
      # so the retry goes through. A marker that cannot be left points nowhere, so no edit is denied twice.
      #: (String, String) -> bool
      def point_now?(context, kind)
        return false if @markers.marked?(context, kind)

        @markers.mark(context, kind)
      end

      # Forgets which pages session's main thread was pointed at, as its context was compacted or cleared, so each
      # kind is asked again; its subagents' contexts, kept apart, are left as they are. A session id that is no plain
      # name forgets nothing.
      #: (String) -> void
      def forget(session)
        @markers.forget(session) if PLAIN.match?(session)
      end
    end
  end
end
