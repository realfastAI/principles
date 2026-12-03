# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../models/added_member_loads"
require_relative "../models/member"
require_relative "../models/members_in_consecutive_sections"
require_relative "../models/maps_holding_file_whole"
require_relative "../models/nearly_matching_maps"
require_relative "../models/member_loading_scopes"
require_relative "../views/map_added_to"
require_relative "../views/consecutive_sections_elsewhere"
require_relative "../views/whole_file_elsewhere"
require_relative "../views/member_sets_overlap"
require_relative "../views/new_loading_scope"
require_relative "../views/member_in_context"

module Principles
  module Controllers
    # A located new member and its before-save map, with reminder facts captured before the map is written.
    class MemberAddition < Command
      #: (Models::Project, tool: RunningTool, map: Models::Principle, member: Hash[String, untyped]) -> void
      def initialize(project, tool:, map:, member:)
        super(project, tool: tool)
        @map = map
        @member = Models::Member.new(member) #: Models::Member
        @joined = joined #: Views::MapAddedTo
      end

      # Locate and report the added member after the caller saved exactly its new map.
      #: (Views::PrintedPrinciple, added_to: Models::Principle) -> Hash[String, untyped]
      def printed(principle, added_to:)
        loads = @project.harness.member_loads(added_to.members)
        in_context = Views::MemberInContext.new(Models::AddedMemberLoads.new(loads.fetch(@member.id)).to_h)
        shared = lines_shared(@member, @map)
        joined = joined_for(added_to, loads)
        map_result.member_added(principle, added: located_member, shared: shared, joined: joined,
                                           cues: [in_context, *other_maps(added_to)])
      end

      private

      # What other maps hold of the new member that the agent judges: consecutive complete sections, its file held
      # whole, and a member set nearly matching the one it joined, added_to.
      #: (Models::Principle)
      #|  -> Array[Views::ConsecutiveSectionsElsewhere | Views::WholeFileElsewhere | Views::MemberSetsOverlap]
      def other_maps(added_to)
        sections = Models::MembersInConsecutiveSections.new(@project, @member).elsewhere(except: @map.id)
        whole = Models::MapsHoldingFileWhole.new(@project, @member).elsewhere(except: @map.id)
        near = Models::NearlyMatchingMaps.new(@project, added_to, @member).elsewhere
        [Views::ConsecutiveSectionsElsewhere.new(sections), Views::WholeFileElsewhere.new(whole),
         Views::MemberSetsOverlap.new(near)]
      end

      # The updated map's after-save context, keeping the reminder facts captured before the write.
      #: (Models::Principle, Hash[String, Models::MemberLoads]) -> Views::MapAddedTo
      def joined_for(added_to, loads)
        no_completed = @audit_records.known_no_completed_audit?(@map.id)
        joined = @joined.with_completeness_question(
          asks: added_to.members.asks_about_completeness?(no_completed_audit: no_completed)
        )
        scopes = Models::MemberLoadingScopes.new(loads)
        joined.with_loading_scope(Views::NewLoadingScope.new(scopes.introduced_by(@member.id)))
      end

      # The new member's id, current lines, the line its paragraph or list item runs on to when it maps only the
      # first, and its stored check, located only after its map was saved.
      #: () -> Hash[String, untyped]
      def located_member
        continues = @project.continues_to(@member.locator)
        { "id" => @member.id }.merge(snapshot(@member.locator).lines)
                              .merge(continues ? { "continues_to_line" => continues } : {})
                              .merge(@member.to_h.slice("check"))
      end

      # The history must inspect the old map before the write, so a batch repeats its reminders only once.
      #: () -> Views::MapAddedTo
      def joined
        history = principle_history(@map.id)
        Views::MapAddedTo.new(keeps_held: (@principles.ids - [@map.id] if @map.keeps_others_held?),
                              correction_may_be_open: history.startable_at_head?,
                              reminded: history.first_add_since_commit?(@map))
      end
    end
  end
end
