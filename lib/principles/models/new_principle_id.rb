# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "../data/map_files"
require_relative "meta_principle"
require_relative "former_principle_ids"
require_relative "project_history"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # An id a new map is about to take, refused unless no map has it, had it before a rename, or has it at committed
    # HEAD.
    class NewPrincipleId
      # A principle id names its principle in lower-kebab-case.
      FORMAT = Data::PrincipleId::FORMAT #: Regexp

      #: (Data::MapFiles, ProjectHistory) -> void
      def initialize(files, history)
        @files = files
        @history = history
      end

      # Refuses id unless it is lower-kebab-case, not yet mapped, not the meta-principle's, which setup starts, and
      # absent at committed HEAD.
      #: (String) -> void
      def refuse(id)
        refuse_unavailable(id)
        FormerPrincipleIds.new(@files).refuse(id)
        MetaPrinciple.refuse_explicit_creation(id)
        refuse_uncommitted_removal(id)
      end

      # Refuses id while its map is still present at committed HEAD, so a removal or id change is committed first.
      #: (String) -> void
      def refuse_uncommitted_removal(id)
        file = @files.relative(id)
        return unless [file, @files.earlier_relative(id)].any? { |path| @history.entry_at_head?(path) }

        raise Error.new("map_removal_not_committed", "#{id}'s map is still present at committed HEAD",
                        "Commit its removal or ID change before recreating #{id}, then retry this command.", file)
      end

      private

      #: (String) -> void
      def refuse_unavailable(id)
        unless id.match?(FORMAT)
          raise Error.new("invalid_id", "#{id} is not lower-kebab-case",
                          "Name the principle in lower-kebab-case, such as express-intent.")
        end
        return unless @files.exist?(id)

        raise Error.new("principle_exists", "#{id} is already mapped",
                        "To change its description: #{Error::EXECUTABLE} change-description #{id} --description TEXT",
                        @files.relative(id))
      end
    end
  end
end
