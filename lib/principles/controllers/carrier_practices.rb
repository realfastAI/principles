# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../models/carrier_kind"
require_relative "../models/pi_project_resources"
require_relative "../views/carrier_practices_page"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # show-carrier-practices KIND: the page of one carrier kind's practices, for an agent judging or editing a member
    # of that kind to read beyond the check a request prints. It writes nothing.
    class CarrierPractices < Command
      #: (String, String?, Hash[String, untyped]) -> Views::Lines
      def call(command, _id, options)
        naming_the_executable do
          unknown(command) unless command == "show-carrier-practices"

          kind = options.fetch("kind")
          named = pi_practice?(kind) ? kind : Models::CarrierKind.named(kind)
          Views::CarrierPracticesPage.of(named).printed
        end
      end

      private

      #: (String) -> bool
      def pi_practice?(kind)
        Models::PiProjectResources::PRACTICES.include?(kind) &&
          !@project.pi.resources(running_in_pi: @tool.runs_from.reports_run_by_pi_extension?).nil?
      end
    end
  end
end
