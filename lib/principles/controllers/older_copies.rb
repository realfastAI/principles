# typed: strict
# frozen_string_literal: true

require_relative "../models/audit_records"
require_relative "../models/project"
require_relative "../models/record_format"
require_relative "../models/running_install"
require_relative "../error"
require_relative "../models/map_format_raise"
require_relative "../views/map_format_raised"
require_relative "../views/record_waiting_on_an_upgrade"
require_relative "../views/records_waiting_on_an_upgrade"
require_relative "../views/files_too_new"
require_relative "../views/update_this_copy"
require_relative "../views/upgrade_steps"
require_relative "running_tool"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # What a command says of copies of principles older than another: which principles' records wait on an upgrade
    # of this copy, what a map write does to the format they read, and the steps that upgrade a teammate's copy where
    # a write would lock it out. It is not a command: Command hands it what the commands print about older copies,
    # which keeps Command within RuboCop's class-length limit.
    class OlderCopies
      # project gives the install the running copy belongs to, read only when a refusal needs it; tool says which copy
      # that is and where this run comes from, since only a run from the plugin is one of those installs.
      #: (Models::AuditRecords, project: Models::Project, tool: RunningTool) -> void
      def initialize(audit_records, project:, tool:)
        @audit_records = audit_records
        @project = project
        @tool = tool
        freeze
      end

      # Principle id as waiting on an upgrade, when a later copy wrote its record.
      #: (String) -> Views::RecordWaitingOnAnUpgrade?
      def waiting_on_an_upgrade(id)
        format = @audit_records.newer_format(id) or return
        Views::RecordWaitingOnAnUpgrade.new(principle: id, format: format.number, first_release: format.first_release,
                                            newest: Models::RecordFormat::NEWEST)
      end

      # Each of ids whose record a later copy wrote, with how to update this copy to the release the newest needs.
      #: (Array[String]) -> Views::RecordsWaitingOnAnUpgrade
      def all_waiting_on_an_upgrade(ids)
        formats = ids.filter_map { @audit_records.newer_format(it) }
        newest = formats.max_by(&:number)
        return Views::RecordsWaitingOnAnUpgrade::NONE unless newest

        waiting = Views::FilesTooNew.new("rewrite them", several: formats.size > 1, release: newest.first_release)
        update = under_pi? ? "#{newest.update_either_way}." : update_this_copy.steps(waiting)
        Views::RecordsWaitingOnAnUpgrade.new(ids.filter_map { waiting_on_an_upgrade(it) }, update:)
      end

      # The line saying principle id's audits wait on an upgrade, as a field to print beside it, or none.
      #: (String) -> Hash[String, String]
      def waiting_beside(id) = all_waiting_on_an_upgrade([id]).beside

      # Runs a format raise's refuse_unless, which refuses only a write locking older copies out of what they read,
      # giving its refusal the steps that upgrade a teammate's copy older than release, for the agent to relay.
      #: (String) { () -> void } -> void
      def with_upgrade_steps(release, &)
        yield
      rescue Error => e
        raise e.including(upgrade_steps(release).to_h)
      end

      # What a map write does to its map's format, as raise_of weighs it, to print beside its result, once a raise
      # that would lock an older copy out was refused, with the upgrade steps, unless options' --raise-format agreed to
      # it. options are given only by a command that takes --raise-format, whose write names the format it kept, so the
      # agent need not reread the map. unnamed is the map as it would be with a new member's name and reason left out,
      # whose format the refusal weighs.
      #: (Models::MapFormatRaise, Hash[String, untyped]?, Models::Principle?) -> Views::MapFormatRaised
      def map_format(raise_of, options, unnamed)
        agreed = options&.fetch("raise_format", nil) == true
        # A map raise refuses only a raise to a format some release first reads, so its release is never empty then.
        with_upgrade_steps(raise_of.to_h.fetch(:release).to_s) { raise_of.refuse_unless(agreed:, unnamed:) }
        Views::MapFormatRaised.new(raise_of.id, **raise_of.to_h, kept: !options.nil? && raise_of.kept?)
      end

      # line, a field saying a write may or would lock older copies out, with the steps that upgrade a teammate's copy
      # older than release beside it; nothing where line is empty.
      #: (Hash[String, String], String) -> Hash[String, String]
      def beside(line, release) = line.empty? ? line : line.merge(upgrade_steps(release).to_h)

      # refusal saying how to update the copy running, where only that clears it or what it is beside; any other refusal
      # as it is. Under Pi it keeps the model's words, since no record of an install names the extension's copy.
      #: (Error) -> Error
      def saying_how_to_update(refusal)
        refusal.saying_the_update do |outdated|
          under_pi? ? outdated.payload.fetch("repair") : update_this_copy.for(files(outdated.undone))
        end
      end

      # The line saying the plugin was updated while the copy running ran, which a reload loads; nil unless it was.
      #: () -> String?
      def newer_installed = update_this_copy.newer_installed

      # As a session starts, what the copy running is too old for of newer_maps and the records of ids, then how to
      # update it, once for both, or the command that says how where the conversation goes on from one already told.
      # Where a later copy wrote none, the line saying the plugin was updated while this copy ran, or nothing. Under Pi,
      # the line for each record, since the refusal of those maps is printed apart.
      #: (Models::NewerMaps, Array[String], told: String?) -> Array[String]
      def at_session_start(newer_maps, ids, told:)
        waiting = all_waiting_on_an_upgrade(ids)
        return waiting.lines if under_pi?

        too_new = too_new_of(newer_maps, waiting) or return [newer_installed].compact

        [told ? update_this_copy.still(too_new, told) : update_this_copy.at_session_start(too_new)]
      end

      private

      # Whether the copy running is the Pi extension's, which no record of an install names.
      #: () -> bool
      def under_pi? = @tool.runs_from.reports_run_by_pi_extension?

      # What the copy running is too old for of newer_maps and the records waiting, as one; nil where a later copy wrote
      # none.
      #: (Models::NewerMaps, Views::RecordsWaitingOnAnUpgrade) -> Views::FilesTooNew?
      def too_new_of(newer_maps, waiting)
        maps = newer_maps.refusal&.then { files(it.undone) }
        [maps, waiting.too_new].compact.reduce(:and)
      end

      #: (OutdatedCopyError::Undone) -> Views::FilesTooNew
      def files(undone) = Views::FilesTooNew.new(undone.deed, several: undone.several, release: undone.release)

      # How to update the copy running.
      #: () -> Views::UpdateThisCopy
      def update_this_copy
        install = running_install
        Views::UpdateThisCopy.new(version: @tool.version, state: install.state, install: install.names,
                                  updated_to: install.updated_to)
      end

      # The install the copy running belongs to.
      #: () -> Models::RunningInstall
      def running_install
        return Models::RunningInstall.from_command_line(@tool.version) unless @tool.runs_from.plugin?

        @project.installed_plugins.running(@tool.copy)
      end

      # The steps naming the install this run comes from, by its id and scope, when a record names it: another install
      # recorded here may be a cached copy no session loads.
      #: (String) -> Views::UpgradeSteps
      def upgrade_steps(release)
        Views::UpgradeSteps.new(release, running_install.names)
      end
    end
  end
end
