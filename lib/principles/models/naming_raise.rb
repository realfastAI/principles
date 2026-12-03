# typed: strict
# frozen_string_literal: true

module Principles
  module Models
    # The raise that naming one of a stored map's members makes: the format the map is, the format naming writes and
    # the first release that reads it, which list-principles' naming nudge states. A plain class, not ::Data.define,
    # since Sorbet's strict level needs a signature for each reader, which ::Data.define's lack.
    class NamingRaise
      #: (from: Integer, to: Integer, release: String) -> void
      def initialize(from:, to:, release:)
        @from = from
        @to = to
        @release = release
        freeze
      end

      #: Integer
      attr_reader :from, :to

      #: String
      attr_reader :release
    end
  end
end
