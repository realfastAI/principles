# typed: strict
# frozen_string_literal: true

require_relative "../data/carrier_page_markers"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Which carrier kinds' practices pages each session was pointed at before its first edit of that kind, kept in the
    # temporary folder, so each kind is asked once a session and a new session asks again.
    class CarrierPagesShown
      #: (String) -> void
      def initialize(temp_directory)
        @markers = Data::CarrierPageMarkers.new(temp_directory) #: Data::CarrierPageMarkers
        freeze
      end

      # Whether session should be pointed at kind's page now: it has not been yet, and it is recorded as pointed now,
      # so the retry goes through. A marker that cannot be left points nowhere, so no edit is denied twice.
      #: (String, String) -> bool
      def point_now?(session, kind)
        return false if @markers.marked?(session, kind)

        @markers.mark(session, kind)
      end
    end
  end
end
