# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../models/placed_bytes"
require_relative "../models/port_declaration"
require_relative "../models/principle_sources"
require_relative "../views/port_steps_page"
require_relative "../views/source_recorded"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # Porting a principle its publisher packaged into this project: show-port-steps prints its steps,
    # and add-source records in the principle's map what the port did with the package.
    class Porting < Command
      #: (String, String?, Hash[String, untyped]) -> untyped
      def call(command, id, options)
        naming_the_executable do
          case command
          when "show-port-steps" then show_port_steps(text(options["path"], "PATH"))
          when "add-source" then add_source(required_id(id), options)
          else unknown(command)
          end
        end
      end

      private

      #: (String) -> Views::Lines
      def show_port_steps(folder)
        package = @project.principle_package(folder)
        mapped = @principles.descriptions { older_copies.saying_how_to_update(it) }
        place = package.place_among(@principles.ids)
        Views::PortStepsPage.new(package.to_h, invocation:, folder: File.expand_path(folder), mapped:, place:).printed
      end

      #: (String, Hash[String, untyped]) -> untyped
      def add_source(id, options)
        map = @principles.find(id)
        package = @project.principle_package(text(options["path"], "PATH"))
        ported = Models::PrincipleSources.new(map).recording(package.id, declared(package, map, options))
        write_map(ported) { |principle| source_recorded(principle, package, ported) }
      end

      # What the options say the port of package into map did, as the map keeps it.
      #: (Models::PrinciplePackage, Models::Principle, Hash[String, untyped]) -> Hash[String, untyped]
      def declared(package, map, options)
        held = ->(path) { @project.held(path) }
        Models::PortDeclaration.new(package, options, members: map.members, held:).entry
      end

      #: (Views::PrintedPrinciple, Models::PrinciplePackage, Models::Principle) -> Hash[String, untyped]
      def source_recorded(principle, package, ported)
        source = Models::PrincipleSources.new(ported).shown(package.id)
        bytes = Models::PlacedBytes.new(source.fetch("placed"), costs: package.costs, loads: member_loads(ported))
        Views::SourceRecorded.new(principle, package_id: package.id, source:, every_session: bytes.to_a).to_h
      end
    end
  end
end
