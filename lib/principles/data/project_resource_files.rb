# typed: strict
# frozen_string_literal: true

require "find"
require "pathname"
require_relative "../error"
require_relative "candidate_files_found"

module Principles
  module Data
    # The local files below a resource path, without following directory links or entering installed packages.
    class ProjectResourceFiles
      #: (String, String) -> bool
      def self.match?(glob, path)
        File.fnmatch?(glob, path, File::FNM_PATHNAME | File::FNM_DOTMATCH | File::FNM_EXTGLOB)
      end

      #: (String) -> String
      def self.clean_path(path) = Pathname.new(path).cleanpath.to_s

      #: (String) -> void
      def initialize(root)
        @root = root
        freeze
      end

      # path is already checked by ProjectFiles against the selected project boundary.
      #: (String) -> Array[String]
      def below(path)
        absolute = File.join(@root, path)
        Find.find(absolute).filter_map { |entry| resource_file(entry, absolute) }
      rescue SystemCallError
        []
      end

      private

      #: (String, String) -> String?
      def resource_file(entry, walk_root)
        prune(entry) if entry != walk_root && File.directory?(entry)
        entry.delete_prefix("#{@root}/") if File.file?(entry) && !File.symlink?(entry)
      end

      #: (String) -> void
      def prune(entry)
        name = File.basename(entry)
        if name.start_with?(".") || CandidateFilesFound::PRUNED_FOLDERS.include?(name) ||
           File.symlink?(entry) || File.exist?(File.join(entry, ".git"))
          Find.prune
        end
      end
    end
  end
end
