# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "member_acknowledgement"
require_relative "../models/acknowledgements_refused"
require_relative "../models/members_across_principles"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # The members one call to acknowledge several names, or its answer does, under each principle that maps them, which
    # Acknowledgements hands over: refused together, since the agent repairs what one refusal names and calls again.
    class MembersToAcknowledge < Command
      # ids are the principles named, and member_ids the members; to_fill is whether the call asks for the answer alone.
      #: (Models::Project, tool: RunningTool, ids: Array[String], member_ids: Array[String],
      #|  ?to_fill: bool) -> void
      def initialize(project, tool:, ids:, member_ids:, to_fill: false)
        super(project, tool: tool)
        @member_ids = member_ids
        @form = to_fill ? %w[--as template] : [] #: Array[String]
        @mapped = Models::MembersAcrossPrinciples.new(
          ids.map { @principles.find(it) }, member_ids
        ) #: Models::MembersAcrossPrinciples
      end

      # The first member none of the principles maps, or nil when each is mapped by one.
      #: () -> String?
      def unmapped = @mapped.unmapped

      # Each principle named, in id order, with the members it maps, as MembersAcrossPrinciples refuses them; refused
      # while any file they are read from is uncommitted, naming every one, and then unless every member can be
      # acknowledged, naming every one that cannot and what to run for the others.
      #: () -> Hash[String, Array[MemberAcknowledgement]]
      def by_principle
        mapped = @mapped.by_principle
        @history.refuse_uncommitted(mapped.to_h { |id, members| [id, files_of(id, members)] }, @member_ids)
        raised = [] #: Array[Models::AcknowledgementRefusal::Raised]
        judged = mapped.to_h { |id, members| [id, members.filter_map { judged(id, it, raised) }] }
        raise Models::AcknowledgementsRefused.new(mapped, raised, form: @form).error unless raised.empty?

        judged
      end

      private

      # Principle id's member member_id with its change found, or nil where it cannot be acknowledged, its refusal added
      # to raised.
      #: (String, String, Array[Models::AcknowledgementRefusal::Raised]) -> MemberAcknowledgement?
      def judged(id, member_id, raised)
        handed(MemberAcknowledgement, principle_id: id, member_id:).tap(&:since_baseline)
      rescue Models::AcknowledgementRefusal::Raised => e
        raised << e
        nil
      end

      # Principle id's map file, and the file each of its members named is in.
      #: (String, Array[String]) -> Array[String]
      def files_of(id, member_ids)
        map = @principles.find(id)
        [@principles.file(id), *member_ids.map { map.member(it).fetch("path") }].uniq
      end
    end
  end
end
