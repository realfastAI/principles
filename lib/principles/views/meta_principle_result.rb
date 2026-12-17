# typed: strict
# frozen_string_literal: true

require_relative "invocation"
require_relative "meta_principle_passage"
require_relative "pi_passage_placement"
require_relative "printed_principle"
require_relative "first_audit"
require_relative "report_hooks_offer"

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # What show-meta-principle-passage prints: the map its printed add-member writes, the facts of the project's entry
    # files, the one passage any of them would take, and the commands that map the passage once the agent has placed
    # it with the user.
    class MetaPrincipleResult
      # The placeholders each printed add-member leaves for the name and reason that justify its member.
      JUSTIFYING = "--name NAME --reason REASON" #: String

      # How the printed add-member commands map the passage: heading is the passage's heading, which they name as
      # its member's section, beside role, the role they give that member; step_role is the role they give a
      # passage the project has that carries one of the passage's steps, and place_role the one they give any other
      # place that has the principles checked, such as a timer or a settings line.
      class PassageMapping
        #: String
        attr_reader :heading, :role, :step_role, :place_role

        #: (heading: String, role: String, step_role: String, place_role: String) -> void
        def initialize(heading:, role:, step_role:, place_role:)
          @heading = heading
          @role = role
          @step_role = step_role
          @place_role = place_role
          freeze
        end
      end

      # mapping is how the printed commands map the passage; in_git says whether a commit can be the member's
      # baseline; pi_extension says the Pi extension runs this session's reports, so the question names the package
      # line that loads it in place of the plugin's setting.
      #: (Invocation, PassageMapping, in_git: bool, ?pi_extension: bool) -> void
      def initialize(invocation, mapping, in_git:, pi_extension: false)
        @invocation = invocation
        @mapping = mapping
        @in_git = in_git
        @pi_extension = pi_extension
        freeze
      end

      # The passage, as the agent pastes it into an entry file, its lines kept.
      #: () -> String
      def passage = MetaPrinciplePassage.new(heading: @mapping.heading).text

      # What the passage presumes of a teammate without principles, given its estimated size: that the Pi extension
      # reports in a Pi session, else the plugin's session-start hook.
      #: (Integer) -> String
      def presumes(estimated_tokens)
        tokens = estimated_tokens.to_s
        if @pi_extension
          Prompts.text("set-principles-up/what-the-passage-presumes-in-pi", estimated_tokens: tokens)
        else
          Prompts.text("set-principles-up/what-the-passage-presumes", estimated_tokens: tokens)
        end
      end

      # The passage as the agent pastes it: its text, its size in bytes and estimated tokens, which loads in every
      # session that loads the entry file it goes in, and what it presumes of a teammate without principles.
      class Passage
        #: Integer
        attr_reader :estimated_tokens

        #: (text: String, bytes: Integer, estimated_tokens: Integer, presumes: String) -> void
        def initialize(text:, bytes:, estimated_tokens:, presumes:)
          @text = text
          @bytes = bytes
          @estimated_tokens = estimated_tokens
          @presumes = presumes
          freeze
        end

        #: () -> Hash[String, untyped]
        def to_h
          { "text" => @text, "bytes" => @bytes, "estimated_tokens" => @estimated_tokens, "presumes" => @presumes }
        end
      end

      # Where the passage can go, as the agent places it from: how this run was started and whether the plugin's
      # session-start hook runs in this session, each root entry file's facts, and the passage.
      class Placement
        # enabled_in_project_settings is the project settings line that enables the plugin, by path and starting_at.
        #: (runs_from: String, session_start_hook_in_this_session: bool, entry_files: Array[Hash[String, untyped]],
        #|  passage: Passage, ?enabled_in_project_settings: Hash[String, String]?) -> void
        def initialize(runs_from:, session_start_hook_in_this_session:, entry_files:, passage:,
                       enabled_in_project_settings: nil)
          @fields = { "runs_from" => runs_from,
                      "session_start_hook_in_this_session" => session_start_hook_in_this_session,
                      "entry_files" => entry_files, "passage" => passage.to_h,
                      "enabled_in_project_settings" => enabled_in_project_settings }.freeze #: Hash[String, untyped]
          @passage = passage
          freeze
        end

        #: () -> Hash[String, untyped]
        def to_h = @fields

        # The passage's estimated size, which loads in every session that loads the entry file it goes in.
        #: () -> Integer
        def estimated_tokens = @passage.estimated_tokens

        # The project settings line that enables the plugin, or nil.
        #: () -> Hash[String, String]?
        def enabling_line = @fields.fetch("enabled_in_project_settings")

        # Whether the plugin's hooks report in this session, so its hook entries need no offer.
        #: () -> bool
        def hooks_run? = @fields.fetch("session_start_hook_in_this_session")
      end

      # The map as the project holds it: already_mapped says the map was there before this run, and
      # members_in_entry_files names its members already in an entry file, by id and path; set_up says the map has a
      # member, so the question asks which keeping step each lacks in place of asking to place the passage.
      class MapInProject
        #: bool
        attr_reader :set_up
        #: bool
        attr_reader :already_mapped

        #: (already_mapped: bool, members_in_entry_files: Array[Hash[String, String]], set_up: bool) -> void
        def initialize(already_mapped:, members_in_entry_files:, set_up:)
          @fields = { "already_mapped" => already_mapped,
                      "members_in_entry_files" => members_in_entry_files }.freeze #: Hash[String, untyped]
          @already_mapped = already_mapped
          @set_up = set_up
          freeze
        end

        #: () -> Hash[String, untyped]
        def to_h = @fields
      end

      # existing_principles lists the project's other principles as list-principles lists them. Outside the plugin,
      # it offers the hook entries that report changed members between audits, as a completed audit does.
      #: (PrintedPrinciple, Placement, MapInProject, existing_principles: Array[Hash[String, untyped]],
      #|  ?pi_placement: PiPassagePlacement?) -> Hash[String, untyped]
      def proposal(principle, placement, map_in_project, existing_principles:, pi_placement: nil)
        { "status" => "question", "principle_id" => principle.id, "map_file" => principle.file,
          "map" => principle.map, **map_in_project.to_h, **placement.to_h, **pi_placement.to_h,
          **hook_setup(placement, mapped: map_in_project.already_mapped || existing_principles.any?),
          "existing_principles" => existing_principles,
          "question" => placement_question(principle, placement, map_in_project, pi_placement&.note.to_s),
          "answer_with" => add_member(principle.id), "next_action" => next_action(principle.id, existing_principles) }
      end

      private

      # The hook entries that report changed members, offered only while the plugin's hooks do not run and once a map
      # exists, since before any map they report nothing.
      #: (Placement, mapped: bool) -> Hash[String, String]
      def hook_setup(placement, mapped:)
        return {} if placement.hooks_run? || !mapped

        { "hook_setup" => ReportHooksOffer.new(@invocation).to_s }
      end

      #: (PrintedPrinciple, Placement, MapInProject, String) -> String
      def placement_question(principle, placement, map_in_project, note)
        map_in_project.set_up ? steps_lacking(principle, placement, note) : question(principle.id, placement, note)
      end

      # What to agree with the user and place, with the command that maps a passage the project has in a step's
      # place, and the one that maps the passage once it is placed. Claude Code's enabling line is offered as the
      # first member only outside Pi, where it makes no session report.
      #: (String, Placement, String) -> String
      def question(id, placement, pi_placement)
        why, enabling_line, enabled_for_the_user_alone = setting_that_keeps_them_held
        place = Prompts.text("set-principles-up/place-the-passage-with-the-user",
                             command: add_member(id), existing: add_existing(id), any_place: add_place(id),
                             why:, enabling_line:, enabled_for_the_user_alone:, pi_placement:)
        return place if @pi_extension

        line = placement.enabling_line or return place

        "#{Prompts.text("set-principles-up/map-the-enabling-line-at-no-edit",
                        path: line.fetch("path"), command: add_enabling_line(id, line))}\n\n#{place}"
      end

      # Why setting principles up matters, the committed setting that runs the reports for the team, and what to say
      # when only the owner has it: the package line that loads the Pi extension in a Pi session, else the plugin's.
      #: () -> [String, String, String]
      def setting_that_keeps_them_held
        if @pi_extension
          return [Prompts.text("set-principles-up/why-set-principles-up-in-pi"),
                  Prompts.text("set-principles-up/name-the-pi-package-line"),
                  Prompts.text("set-principles-up/say-the-pi-package-is-for-the-user-alone")]
        end

        [Prompts.text("set-principles-up/why-set-principles-up"),
         Prompts.text("set-principles-up/name-the-plugins-enabling-line"),
         Prompts.text("set-principles-up/say-the-plugin-is-enabled-for-the-user-alone")]
      end

      # The add-member that maps the project settings line enabling the plugin, located by its literal opening.
      #: (String, Hash[String, String]) -> String
      def add_enabling_line(id, line)
        @invocation.in_project("add-member", id, line.fetch("path"),
                               options: ["--starting-at", line.fetch("starting_at"), "--role", @mapping.place_role,
                                         *JUSTIFYING.split])
      end

      # Each mapped member's place and role, and which keeping step each lacks, with the passage as one way to add a
      # missing step, at its size, and the command that maps another place.
      #: (PrintedPrinciple, Placement, String) -> String
      def steps_lacking(principle, placement, pi_placement)
        members = principle.members.map { |member| "- #{member.fetch("id")}: #{member.fetch("role")}" }.join("\n")
        Prompts.text("set-principles-up/name-the-step-each-member-lacks",
                     members: members, command: add_member(principle.id), any_place: add_place(principle.id),
                     estimated_tokens: placement.estimated_tokens.to_s, pi_placement:)
      end

      # The add-member that maps any other place that has the principles checked, by its path and a role naming the
      # step it runs and what starts it.
      #: (String) -> String
      def add_place(id)
        @invocation.in_project("add-member", id, usage: "PATH --role \"#{@mapping.place_role}\" #{JUSTIFYING}")
      end

      # The add-member that maps a passage the project already has, which carries one of the passage's steps.
      #: (String) -> String
      def add_existing(id)
        @invocation.in_project("add-member", id,
                               usage: "PATH --section \"HEADING\" --role \"#{@mapping.step_role}\" #{JUSTIFYING}")
      end

      #: (String) -> String
      def add_member(id)
        @invocation.in_project("add-member", id,
                               usage: "ENTRY_FILE --section \"#{@mapping.heading}\" --role \"#{@mapping.role}\" " \
                                      "#{JUSTIFYING}")
      end

      # What follows placing the passage: committing it, which outside git is not the member's baseline, and the
      # first full audit, which waits until the project has a principle of its own to keep held.
      #: (String, Array[Hash[String, untyped]]) -> String
      def next_action(id, existing_principles)
        baseline = if @in_git
                     "Then commit .principles/ and the entry file you changed."
                   else
                     "This principle's first full audit gives the passage's member its baseline, since this project " \
                       "is not in git."
                   end
        [baseline, FirstAudit.new(@invocation, in_git: @in_git)
                             .keeping(id, existing_principles: existing_principles)].join(" ")
      end
    end
  end
end
