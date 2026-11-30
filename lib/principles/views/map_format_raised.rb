# typed: strict
# frozen_string_literal: true

module Principles
  module Views
    # One line, where a map write raised its map from one format to another that releases of principles before
    # release cannot read, so the agent knows before committing it that those copies will refuse it.
    # A write leaving the format as it was, or raising it to one every release reads, prints nothing.
    class MapFormatRaised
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

        { "format_raised" => "This raised #{@id}'s map from format #{@from} to #{@to}; principles before " \
                             "#{@release} can no longer read it." }
      end
    end
  end
end
