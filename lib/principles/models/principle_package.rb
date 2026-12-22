# typed: strict
# frozen_string_literal: true

require_relative "../data/project_files"
require_relative "../data/schema_check"
require_relative "../data/shipped_packages"
require_relative "../error"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # A principle as its publisher packages it for another project to port: principle.json in a folder of its own,
    # usually outside the project, saying what the principle is and each kind of place that carries it.
    class PrinciplePackage
      # The newest package format this version reads.
      NEWEST_FORMAT = 1
      # What a refusal calls the file, which PATH names by its folder.
      NAMED = "principle.json" #: String
      # The repair of a file at fault, which the agent porting it does not own.
      ITS_PUBLISHERS = "Tell its publisher, or use a copy that is whole: the file is its publisher's, so do not " \
                       "repair it here." #: String
      # The repair of a PATH with no such file.
      NO_PACKAGE_THERE = "Give PATH as the folder that holds the package's #{NAMED}.".freeze #: String

      # The full path of each package that came with this copy of the tool.
      #: () -> Array[String]
      def self.shipped_folders = Data::ShippedPackages.folders

      # The package in folder, refused unless its principle.json is whole and in a format this version reads.
      #: (Data::ProjectFiles, String) -> PrinciplePackage
      def self.read(files, folder)
        path = "#{folder.chomp("/")}/#{NAMED}"
        fields = parsed(files, path)
        refuse_newer(fields, path)
        new(Data::SchemaCheck.new("principle-package").checked(fields, code: "invalid_package", source: path,
                                                                       repair: ITS_PUBLISHERS, named: NAMED), path)
      end

      #: (Data::ProjectFiles, String) -> untyped
      def self.parsed(files, path)
        files.read_json(path, named: NAMED)
      rescue Error => e
        code = e.payload.fetch("code")
        raise Error.new(code, e.message, code == "unreadable_file" ? NO_PACKAGE_THERE : ITS_PUBLISHERS, path)
      end
      private_class_method :parsed

      # Refuses a newer format before the shape is checked, since this version does not know that shape.
      #: (untyped, String) -> void
      def self.refuse_newer(fields, path)
        format = fields.is_a?(Hash) ? fields["format"] : nil
        return unless format.is_a?(Integer) && format > NEWEST_FORMAT

        raise OutdatedCopyError.new("newer_package_format",
                                    "#{NAMED} is format #{format}, and this version reads up to #{NEWEST_FORMAT}",
                                    "Update the installed principles plugin or gem, then run the command again. " \
                                    "Leave the package as it is: it is not broken.",
                                    OutdatedCopyError::Undone.new("read this package")).including("path" => path)
      end
      private_class_method :refuse_newer

      # fields are principle.json's, in its schema's shape, read from path.
      #: (Hash[String, untyped], String) -> void
      def initialize(fields, path)
        @fields = fields
        refuse("names no kind of place", path) if kind_ids.empty?
        repeated = kind_ids.tally.select { |_, count| count > 1 }.keys
        refuse("has more than one kind with id #{repeated.join(", ")}", path) unless repeated.empty?
        freeze
      end

      #: () -> String
      def id = @fields.fetch("id")

      #: () -> String
      def version = @fields.fetch("version")

      #: () -> String
      def publisher = @fields.fetch("publisher")

      # Its fields as its publisher wrote them, to print.
      #: () -> Hash[String, untyped]
      def to_h = @fields

      # The bytes each kind that every session loads costs its publisher, by the kind's id, for each that says.
      #: () -> Hash[String, Integer]
      def costs = @fields.fetch("kinds").select { it.key?("cost") }.to_h { [it.fetch("id"), it.fetch("cost")] }

      # What the publisher calls the kind of place with kind_id, or nil when the package has none.
      #: (String) -> String?
      def kind_name(kind_id) = @fields.fetch("kinds").find { it.fetch("id") == kind_id }&.fetch("name")

      # The id of each kind of place that carries the principle, in the publisher's order.
      #: () -> Array[String]
      def kind_ids = @fields.fetch("kinds").map { it.fetch("id") }

      # Which principle here it is ported into, given the ids mapped: "new" where none is, "its_id_is_mapped" where one
      # has its id, which a second cannot take, else "agent_chooses", since only a reader can say one says the same.
      #: (Array[String]) -> String
      def place_among(mapped_ids)
        return "new" if mapped_ids.empty?

        mapped_ids.include?(id) ? "its_id_is_mapped" : "agent_chooses"
      end

      private

      #: (String, String) -> bot
      def refuse(fault, path) = raise(Error.new("invalid_package", "#{NAMED} #{fault}", ITS_PUBLISHERS, path))
    end
  end
end
