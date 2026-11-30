# typed: strict
# frozen_string_literal: true

module Principles
  module Models
    # What saving a map does to its format, against the map as stored, and the first release of principles that
    # reads the new format where an earlier release cannot, so a write locking out older copies can say so.
    class MapFormatRaise
      # The first release that reads each map format some earlier release cannot: every release reads formats 1 and
      # 2, 0.1.3 reads up to 2 and 0.1.4 up to 4, as each tag's Data::MapFiles::NEWEST_FORMAT says (checked
      # 2026-11-30 with git grep on v0.0.1, v0.1.3 and v0.1.4).
      FIRST_READ_IN = { 4 => "0.1.4", 5 => "0.1.5" }.freeze #: Hash[Integer, String]

      # principles are the project's mapped principles, holding map as stored, if it is; map is it as it will be saved.
      #: (MappedPrinciples, Principle) -> void
      def initialize(principles, map)
        @from = principles.mapped?(map.id) ? principles.find(map.id).format : 1 #: Integer
        @to = map.format #: Integer
        freeze
      end

      # The format it was, the format it will be, and the release that first reads it where it rose to a format an
      # earlier release cannot read, else nil.
      #: () -> { from: Integer, to: Integer, release: String? }
      def to_h = { from: @from, to: @to, release: (FIRST_READ_IN[@to] if @to > @from) }
    end
  end
end
