# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "member_justification"
require_relative "naming_raise"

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
        stored = principles.find(map.id) if principles.mapped?(map.id)
        @id = map.id #: String
        @from = stored ? stored.format : 1 #: Integer
        @stored = !stored.nil? #: bool
        @to = map.format #: Integer
        # Whether the stored map holds a member an older copy reads, which the raise would lock that copy out of.
        @locks_out = stored ? !stored.members.empty? : false #: bool
        freeze
      end

      # The id of the principle whose map is written.
      #: String
      attr_reader :id

      # Refuses the write before it is made when it would raise a map that holds members to a format some earlier
      # release cannot read, unless the agent agreed to the raise: one teammate on an older copy and the map is lost to
      # them. A new or empty map holds nothing such a copy read, so it is never refused. unnamed is the map as it would
      # be with a new member's name and reason left out, whose format the repair weighs when given.
      #: (agreed: bool, ?unnamed: Principle?) -> void
      def refuse_unless(agreed:, unnamed: nil)
        release = to_h.fetch(:release)
        return if agreed || !@locks_out || !release

        raise Error.new("format_raise_not_agreed",
                        "This would raise #{@id}'s map from format #{@from} to #{@to}; principles before #{release} " \
                        "could no longer read it. Nothing was written.",
                        "If every copy of principles that reads this map is #{release} or later, run the same " \
                        "command again with --raise-format; if not, #{until_they_are(unnamed)}")
      end

      # Whether the write leaves a stored map's format where it was.
      #: () -> bool
      def kept? = @stored && @to == @from

      # Whether raising the stored map to format would lock out an older copy that reads it, as refuse_unless refuses.
      #: (Integer) -> bool
      def locks_out_at?(format) = @locks_out && format > @from && FIRST_READ_IN.key?(format)

      # The raise that naming one of the stored map's members makes, as the format it is, the one naming writes and the
      # first release reading that, where it would lock an older copy out as refuse_unless refuses; else nil.
      #: () -> NamingRaise?
      def naming
        format = MemberJustification::FORMAT
        NamingRaise.new(from: @from, to: format, release: FIRST_READ_IN.fetch(format)) if locks_out_at?(format)
      end

      # What to do while an older copy reads the map: add the new member without its name and reason where unnamed, the
      # map as saved so, locks no copy out; else leave the map, saying why, when there is a member, that does not help.
      #: (Principle?) -> String
      def until_they_are(unnamed)
        return "leave the map as it is until they are." unless unnamed

        format = unnamed.format
        unless locks_out_at?(format)
          return "run it again without --name and --reason, which adds the member at the map's own format, and name " \
                 "it with change-member-name and change-member-reason once they are."
        end

        "leave the map as it is until they are: without --name and --reason this member still needs format " \
          "#{format}, which principles before #{FIRST_READ_IN.fetch(format)} cannot read."
      end

      # The format it was, the format it will be, and the release that first reads it where it rose to a format an
      # earlier release cannot read, else nil. A new or empty map was read by no older copy, so it was raised from no
      # format and from is nil.
      #: () -> { from: Integer?, to: Integer, release: String? }
      def to_h = { from: (@from if @locks_out), to: @to, release: (FIRST_READ_IN[@to] if @to > @from) }
    end
  end
end
