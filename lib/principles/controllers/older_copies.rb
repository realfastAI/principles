# typed: strict
# frozen_string_literal: true

require_relative "../models/audit_records"
require_relative "../models/project"
require_relative "../models/plugin_enabled_in_project_settings"
require_relative "../models/plugin_upgrade"
require_relative "../models/runs_from"
require_relative "../models/record_format"
require_relative "../error"
require_relative "../models/map_format_raise"
require_relative "../views/map_format_raised"
require_relative "../views/record_waiting_on_an_upgrade"
require_relative "../views/upgrade_steps"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # What a command says of copies of principles older than another: which principles' records wait on an upgrade
    # of this copy, what a map write does to the format they read, and the steps that upgrade a teammate's copy where
    # a write would lock it out. It is not a command: Command hands it what the commands print about older copies,
    # which keeps Command within RuboCop's class-length limit.
    class OlderCopies
      # project gives the plugins Claude Code installed for it, read only when a refusal needs them; runs_from says
      # where this run comes from, since only a run from the plugin is one of those copies.
      #: (Models::AuditRecords, project: Models::Project, runs_from: Models::RunsFrom) -> void
      def initialize(audit_records, project:, runs_from:)
        @audit_records = audit_records
        @project = project
        @runs_from = runs_from
        freeze
      end

      # Principle id as waiting on an upgrade, when a later copy wrote its record.
      #: (String) -> Views::RecordWaitingOnAnUpgrade?
      def waiting_on_an_upgrade(id)
        format = @audit_records.newer_format(id) or return
        Views::RecordWaitingOnAnUpgrade.new(principle: id, format: format.number, first_release: format.first_release,
                                            newest: Models::RecordFormat::NEWEST, update: format.update_either_way)
      end

      # The line saying principle id's audits wait on an upgrade, as a field to print beside it, or none.
      #: (String) -> Hash[String, String]
      def waiting_beside(id) = waiting_on_an_upgrade(id)&.beside || {}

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

      private

      # The steps naming each copy of the plugin installed here, by its id and scopes, on a run from the plugin; a
      # run from the command line is not one of those copies, so its steps name none.
      #: (String) -> Views::UpgradeSteps
      def upgrade_steps(release)
        return Views::UpgradeSteps.new(release) unless @runs_from.plugin?

        upgrades = Models::PluginUpgrade.installed(@project.installed_plugins,
                                                   Models::PluginEnabledInProjectSettings::PLUGIN)
        copies = upgrades.map { { name: it.name, marketplace: it.marketplace, scopes: it.scopes } }
        Views::UpgradeSteps.new(release, copies)
      end
    end
  end
end
