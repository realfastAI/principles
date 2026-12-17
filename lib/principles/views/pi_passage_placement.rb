# typed: strict
# frozen_string_literal: true

require_relative "prompts"

module Principles
  module Views
    # Pi's root-entry report and what it means for placing the passage.
    class PiPassagePlacement
      #: (Hash[String, untyped], selected_path: String?) -> void
      def initialize(entry_file, selected_path:)
        @entry_file = entry_file.freeze #: Hash[String, untyped]
        @selected_path = selected_path
        freeze
      end

      #: () -> Hash[String, untyped]
      def to_h = { "pi_entry_file" => @entry_file }

      #: () -> String
      def note
        path = @selected_path
        text = if path
                 Prompts.text("set-principles-up/place-the-passage-in-pis-root-entry", path:)
               else
                 Prompts.text("set-principles-up/confirm-the-pi-root-entry-before-placement")
               end
        "\n\n#{text}"
      end
    end
  end
end
