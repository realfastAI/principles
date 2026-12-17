# typed: strict
# frozen_string_literal: true

require_relative "pi_root_entry"
require_relative "pi_project_resources"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Whether Pi is in use in the project, and what Pi reads there when it is: the root entry Pi selects and the
    # resources a trusted project gives it. Pi is in use when the project has a root .pi folder, or when the Pi
    # extension runs the command.
    class PiUse
      #: (Data::ProjectFiles) -> void
      def initialize(files)
        @files = files
        freeze
      end

      # Whether the project has its own root .pi folder.
      #: () -> bool
      def local? = @files.local_folder?(".pi")

      # The root entry Pi selects, or nil where Pi is not in use.
      #: (running_in_pi: bool) -> PiRootEntry?
      def root_entry(running_in_pi:) = (PiRootEntry.read(@files) if in_use?(running_in_pi:))

      # The resources Pi reads in the project, or nil where Pi is not in use.
      #: (running_in_pi: bool) -> PiProjectResources?
      def resources(running_in_pi:) = (PiProjectResources.read(@files) if in_use?(running_in_pi:))

      private

      #: (running_in_pi: bool) -> bool
      def in_use?(running_in_pi:) = running_in_pi || local?
    end
  end
end
