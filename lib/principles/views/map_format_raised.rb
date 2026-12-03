# typed: strict
# frozen_string_literal: true

module Principles
  module Views
    # One line, where a map write raised its map from one format to another that releases of principles before
    # release cannot read, so the agent knows before committing it that those copies will refuse it.
    # A raise to a format every release reads prints nothing. A map no older copy read, as from nil says, was raised
    # from nothing, so the line names only the format written. A write told kept, one that could have raised the map
    # and left its format where it was, names the format it kept, so the agent need not reread the map to learn it.
    class MapFormatRaised
      #: (String, from: Integer?, to: Integer, release: String?, ?kept: bool) -> void
      def initialize(id, from:, to:, release:, kept: false)
        @id = id
        @from = from
        @to = to
        @release = release
        @kept = kept
        freeze
      end

      #: () -> Hash[String, String]
      def to_h
        return { "format_kept" => "This wrote #{@id}'s map at format #{@to}, unchanged." } if @kept
        return {} unless @release

        { "format_raised" => @from ? raised(@from) : written }
      end

      private

      #: (Integer) -> String
      def raised(from)
        "This raised #{@id}'s map from format #{from} to #{@to}; principles before #{@release} can no longer read it."
      end

      #: () -> String
      def written
        "This wrote #{@id}'s map at format #{@to}; principles before #{@release} cannot read it."
      end
    end
  end
end
