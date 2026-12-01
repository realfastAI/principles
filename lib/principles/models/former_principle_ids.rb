# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "../data/map_files"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The ids principles had before change-principle-id renamed them, as each map lists them under former_ids, so an
    # old id is refused naming the new one rather than read as never mapped.
    class FormerPrincipleIds
      #: (Data::MapFiles) -> void
      def initialize(files)
        @files = files
      end

      # Refuses id when a map lists it as a former id, naming that map's id now.
      #: (String) -> void
      def refuse(id)
        now = renamed_to(id) or return
        raise Error.new("principle_renamed", "#{id} was renamed to #{now}",
                        "Use #{now}: #{Error::EXECUTABLE} show-principle #{now}", @files.relative(now))
      end

      private

      # The id of the map listing id as a former id, or nil; a map that cannot be read lists none.
      #: (String) -> String?
      def renamed_to(id)
        @files.ids.find do |other|
          Array(@files.read(other)["former_ids"]).include?(id)
        rescue Error
          false
        end
      end
    end
  end
end
