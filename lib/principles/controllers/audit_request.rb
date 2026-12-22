# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../models/uncommitted_files"
require_relative "acknowledgement"
require_relative "acknowledgements"
require_relative "full_audit_request"
require_relative "open_correction"
require_relative "open_finding_decisions"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # Starting an audit: start-audit hands the agent the request its options ask for, which FullAuditRequest builds for
    # a full audit, Acknowledgement and Acknowledgements for members, and OpenFindingDecisions for open findings.
    class AuditRequest < Command
      #: (String, String?, Hash[String, untyped]) -> untyped
      def call(command, id, options)
        id = required_id(id)
        asked(id, options)
      rescue Error => e
        raise unless e.payload.fetch("code") == "uncommitted_files"

        # Only this command knows the whole call, which the model that found the files is not told.
        again = invocation.repeating(command, [id, *options["other_ids"]], options.except("other_ids", "project"))
        raise e.including("repair" => Models::UncommittedFiles.repair_starting_again_with(again))
      end

      private

      # The audit start-audit's options ask for: a one-member audit with --member, a decision on the open
      # findings with --open-findings, else a full audit, refusing --write-ups; an audit's answer alone with
      # --as template.
      #: (String, Hash[String, untyped]) -> Hash[String, untyped]
      def asked(id, options)
        refuse_write_ups(id) if options["write_ups"]
        naming_the_executable { @audit_records.refuse_newer(id, version: @tool.version) }
        ids = [id, *options.fetch("other_ids", [])]
        return acknowledge(ids, options.fetch("member"), to_fill: options["as"] == "template") if options["member"]
        return handed(OpenFindingDecisions).decide(id, to_fill: options["as"] == "template") if options["open_findings"]

        full_audit(id, options)
      end

      # Refuses --write-ups, which --open-findings replaced for one release, printing the request for principle id
      # that replaces it (013 R12).
      #: (String) -> bot
      def refuse_write_ups(id)
        raise Error.new("replaced_option",
                        "--write-ups is replaced by --open-findings, which also changes a finding's wait and action",
                        "Run instead: #{invocation.in_project("start-audit", id, usage: "--open-findings")}")
      end

      # A full audit's index, which the agent chooses parts from, unless the request is asked whole with --as request,
      # or with --as template its answer alone, or with --instruction one instruction field of it, or with --part
      # other parts of it, or one member's slot of the answer beside --as template.
      #: (String, Hash[String, untyped]) -> Hash[String, untyped]
      def full_audit(id, options)
        naming_the_executable do
          full = handed(FullAuditRequest, principle_id: id)
          next full.instruction(options["instruction"]) if options["instruction"]
          next full_part(full, options) if options["part"]

          in_form(full, options["as"], id)
        end
      end

      # The full audit's request of principle id in the form --as names, or its index when none is named: with
      # read-to-judge, the index and every part the agent judges from; with template, the answer to fill, which while
      # the audit's correction is open is that correction's, as the index's next step gives.
      #: (FullAuditRequest, String?, String) -> Hash[String, untyped]
      def in_form(full, form, id)
        case form
        when "template" then answer_to_fill(full, id)
        when "request" then full.printed
        when "read-to-judge" then full.read_to_judge
        else full.part([Views::ContextParts::INDEX])
        end
      end

      # The answer to fill for principle id's full audit: its correction's while that is open, else the assessment's.
      #: (FullAuditRequest, String) -> Hash[String, untyped]
      def answer_to_fill(full, id)
        @audit_records.find(id)&.correction ? handed(OpenCorrection).correction_to_fill(id) : full.to_fill
      end

      # The part of the request --part names, or beside --as template the member's slot of the answer it names.
      #: (FullAuditRequest, Hash[String, untyped]) -> Hash[String, untyped]
      def full_part(full, options)
        parts = options.fetch("part")
        options["as"] == "template" ? full.slot_to_fill(parts) : full.part(parts, window: options["logged_requests"])
      end

      # A one-member audit of the member --member names, or of several members in one request, or of the
      # members several principles map, or its answer alone to fill.
      #: (Array[String], Array[String], to_fill: bool) -> Hash[String, untyped]
      def acknowledge(ids, member_ids, to_fill:)
        id = ids.fetch(0)
        return handed(Acknowledgements).across(ids, member_ids, to_fill:) if ids.size > 1
        return handed(Acknowledgements).several(id, member_ids, to_fill:) if member_ids.size > 1

        acknowledgement = handed(Acknowledgement)
        member_id = member_ids.first.to_s

        to_fill ? acknowledgement.to_fill(id, member_id) : acknowledgement.start(id, member_id)
      end
    end
  end
end
