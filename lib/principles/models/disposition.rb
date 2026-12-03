# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "answer_fields"
require_relative "answer_place"
require_relative "answer_text"
require_relative "check_to_add"
require_relative "disposition_placeholders"
require_relative "disposition_text_field"
require_relative "fix_only_fields"
require_relative "plugin_reference"
require_relative "unfixed_part"
require_relative "unfinished_field"
require_relative "waits_on"
require_relative "write_up_pointer"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # One disposition of a correction answer: the action the agent chose for one finding, why, its evidence and
    # where it is written up, and the members a fix claims it changed. The agent's AnswerFields check each field
    # and locate each piece of evidence in the project. Its readers read what the agent gave, so callers ask them
    # only once CorrectionAnswer has checked every disposition, and found none of its fields unfinished, its action
    # among them.
    class Disposition
      ACTIONS = %w[fixed deferred accepted disagreed].freeze #: Array[String]

      # at is the disposition's place in the answer, such as /dispositions/0, which a refusal about its pointers names.
      # samples is the answer guide's disposition for each action, whose text illustrates each field. subject is whose
      # disposition a refusal names it as: its finding's, or the unfixed part's of the fix that gives it.
      #: (untyped, AnswerFields, at: String, samples: Hash[String, untyped], ?subject: String) -> void
      def initialize(disposition, fields, at:, samples:, subject: "Finding #{disposition["finding_id"]}")
        @disposition = disposition
        @fields = fields
        @samples = samples
        @place = AnswerPlace.new(at, subject) #: AnswerPlace
        freeze
      end

      #: () -> untyped
      def finding_id = @disposition["finding_id"]

      # The disposition as the agent gave it.
      #: () -> untyped
      def to_h = @disposition

      #: () -> String
      def action = @disposition.fetch("action")

      #: () -> bool
      def fixed? = action == "fixed"

      # The members a fix says it changed; none from a disposition that omits them, as one not fixed may.
      #: () -> Array[String]
      def changed_members = @disposition.fetch("changed_members", [])

      # The project file where the finding is written up, if anywhere; none for a write-up at a url.
      #: () -> String?
      def recorded_path = recorded_at&.file

      # What the audit record keeps of this disposition beside its finding: the action, and its reason, which for a fix
      # says what changed, where the problem escaped and its countermeasure, for the next full audit to check;
      # where the finding is written up, what a deferral waits on and the check it lacks, when given.
      #: () -> Hash[String, untyped]
      def recorded_outcome
        { "action" => action, "reason" => @disposition["reason"], "recorded_at" => recorded_at&.to_h,
          "waits_on" => @disposition["waits_on"], "check_to_add" => @disposition["check_to_add"] }.compact
      end

      # Where the finding is written up, if anywhere, as checked_fields located it.
      #: () -> WriteUpPointer?
      def recorded_at
        fields = @disposition["recorded_at"]
        WriteUpPointer.new(fields) if fields
      end

      # Each field this disposition leaves for the agent still: an action that is not one of the four, the reason
      # left empty, as the template's placeholder or as the answer guide's sample, and so a fix's reassessment,
      # which applies to no other action, and a waits_on left as the guide's sample.
      #: () -> Array[UnfinishedField]
      def unfinished = [*unchosen_action, *unwritten_text, *lines_left_as_samples, *unfixed_part&.unfinished]

      # The part of its finding a fix leaves unfixed, as the agent gave it, or nil when it gives none.
      #: () -> UnfixedPart?
      def unfixed_part
        part = @disposition["unfixed_part"]
        return unless part

        place = AnswerPlace.new(@place.child("unfixed_part").pointer, "Finding #{finding_id} unfixed_part")
        own = Disposition.new(part.except("id", "problem").merge("finding_id" => part["id"]), @fields,
                              at: place.pointer, samples: @samples, subject: place.subject)
        UnfixedPart.new(part, of: self, outcome: own, place:)
      end

      # The members this disposition claims it changed, refusing it unless its other fields are sound: only a fix
      # claims any, and each must be among the members that changed. CorrectionAnswer has checked its action and
      # that it wrote each field.
      #: (Array[String]) -> Array[untyped]
      def claimed_members(changed)
        action = @disposition["action"]
        checked_fields
        unfixed_part&.check
        members = @fields.array(fix_fields.list("changed_members"), "changed_members")
        entries = @disposition.fetch("changed_map_entries", []) + @disposition.fetch("removed_members", [])
        action == "fixed" ? fixed_members(members, entries, changed) : fix_fields.unclaimed(members, entries)
      end

      private

      # The template leaves each action null, or as its placeholder, since choosing it is the agent's call; a null,
      # placeholder or unknown one is left for the agent, with the four to choose from.
      #: () -> UnfinishedField?
      def unchosen_action
        action = @disposition["action"]
        return if ACTIONS.include?(action)

        unchosen = action.nil? || DispositionPlaceholders.action_left?(action)
        problem = unchosen ? "is not chosen" : "is #{action.inspect}, not one of the four"
        UnfinishedField.new(@place.child("action"), "action",
                            problem:, repair: "Set its action to one of fixed, deferred, accepted or disagreed.")
      end

      # The reason, and a fix's reassessment, when left empty, as the template's placeholder or as the
      # answer guide's sample for this action.
      #: () -> Array[UnfinishedField]
      def unwritten_text
        action = @disposition["action"]
        fields = DispositionPlaceholders::TEXT_FIELDS
        required = action == "fixed" ? fields : fields.slice("reason")
        required.filter_map do |name, field|
          field.left_in(@disposition[name], @place.child(name), name, sample: @samples.dig(action, name))
        end
      end

      # A fix's claimed members, each of which must have changed, as FixOnlyFields checks.
      #: (Array[untyped], Array[untyped], Array[String]) -> Array[untyped]
      def fixed_members(members, entries, changed)
        refuse_plugin_members(members)
        fix_fields.claimed_by_fix(members, entries, changed)
      end

      # A fix never claims a plugin's member changed, whatever its text did: principles never edits an installed
      # plugin's files, which the plugin's next update replaces.
      #: (Array[untyped]) -> void
      def refuse_plugin_members(members)
        plugin = members.select { |id| id.is_a?(String) && PluginReference.in(id) }
        return if plugin.empty?

        raise Error.new("plugin_member_read_only",
                        "Finding #{finding_id} claims a fix to #{plugin.join(", ")}, read from an installed plugin, " \
                        "which principles never edits",
                        "Settle it another way: fix it in the project's own files and claim those; or set its action " \
                        "to deferred, with recorded_at {\"url\": ...} where it is raised upstream; or to accepted.")
      end

      # Each one-line field of a deferral left as the answer guide's sample for its action.
      #: () -> Array[UnfinishedField]
      def lines_left_as_samples
        { "waits_on" => waits_on, "check_to_add" => check_to_add }.filter_map do |name, line|
          line.left_as(@samples.dig(action_given, name), @place.child(name))
        end
      end

      # The check a deferral that waits on no one may say it lacks.
      #: () -> CheckToAdd
      def check_to_add
        CheckToAdd.new(@disposition["check_to_add"], action: action_given, waits_on: @disposition["waits_on"])
      end

      # The one line a deferral may give saying what it waits on.
      #: () -> WaitsOn
      def waits_on = WaitsOn.new(@disposition["waits_on"], action: action_given)

      #: () -> untyped
      def action_given = @disposition["action"]

      # The disposition's evidence and recorded_at, which a deferral must give, if only as null, the one line a
      # deferral may give saying what it waits on, and the check one that waits on no one may say it lacks.
      #: () -> void
      def checked_fields
        locate_pointers
        unrecorded_deferral if @disposition["action"] == "deferred" && !@disposition.key?("recorded_at")
        waits_on.check(code: "invalid_disposition", subject: "Finding #{finding_id}")
        check_to_add.check(code: "invalid_disposition", subject: "Finding #{finding_id}")
      end

      #: () -> FixOnlyFields
      def fix_fields
        FixOnlyFields.new(@disposition,
                          left_reassessment: DispositionPlaceholders::TEXT_FIELDS.fetch("reassessment").placeholder)
      end

      # Each piece of evidence located in the project, and where the finding is written up, there or at a link.
      #: () -> void
      def locate_pointers
        fix_fields.check_removal_evidence if fixed?
        @fields.evidence(fix_fields.list("evidence"), @place.child("evidence"))
        recorded_at = @disposition["recorded_at"]
        @fields.write_up_pointer(recorded_at, @place.child("recorded_at")) if recorded_at
      end

      # A deferral must say where it is written up, or null, so an answer reused from before recorded_at existed
      # cannot drop the pointer silently.
      #: () -> bot
      def unrecorded_deferral
        raise Error.new("invalid_disposition", "Deferred finding #{finding_id} has no recorded_at",
                        "Set recorded_at to where the finding is written up, as #{AnswerFields::WRITE_UP_FORMS}; " \
                        "or to null when it is written up nowhere.")
      end
    end
  end
end
