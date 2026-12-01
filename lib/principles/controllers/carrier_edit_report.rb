# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../models/carrier_edit_input"
require_relative "../models/carrier_pages_shown"
require_relative "../views/carrier_edit_denial"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # report-before-carrier-edit, which a PreToolUse hook on Edit, Write and Bash runs: the first edit of each carrier
    # kind in a session, by either tool, is denied once, its reason naming that kind's practices page, and every other
    # call goes through with nothing printed. It exits 0 whatever it reads.
    class CarrierEditReport < Command
      #: (String, String?, Hash[String, untyped]) -> untyped
      def call(command, _id, options)
        naming_the_executable do
          unknown(command) unless command == "report-before-carrier-edit"

          reported(Models::CarrierEditInput.new(options["stdin"].to_s, @project))
        end
      end

      private

      #: (Models::CarrierEditInput) -> Views::Lines
      def reported(input)
        view = Views::CarrierEditDenial.new(invocation.without_project)
        session = input.session
        return Views::CarrierEditDenial::NOTHING unless session

        shown = Models::CarrierPagesShown.new(@tool.temp_directory)
        kind = input.kinds.find { shown.point_now?(session, it) }
        kind ? view.denied(kind) : Views::CarrierEditDenial::NOTHING
      end
    end
  end
end
