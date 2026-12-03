# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "../data/repository"
require_relative "../data/project_files"
require_relative "../data/candidate_files_found"
require_relative "hook_commands"
require_relative "loaded_files"
require_relative "member"
require_relative "member_file"
require_relative "principle_members"
require_relative "shipped_skill_descriptions"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The project as one commit holds it: each file's text there, read in the file a path's links lead to, since git
    # holds a link as its target's name, and the lines each member's locator finds in that text.
    class ProjectAtCommit
      #: (Data::Repository, Data::ProjectFiles, String) -> void
      def initialize(repository, files, commit)
        @repository = repository
        @files = files
        @commit = commit
        freeze
      end

      # path's text at the commit, or nil when the commit does not hold it.
      #: (String) -> String?
      def text(path) = @repository.text_at(@commit, @files.leads_to(path))

      # The files the project loaded into every session at the commit, from the files there hosts load by
      # convention, each read as text does, with no hooks read, as now; nil when git does not have the commit.
      #: () -> LoadedFiles?
      def always_loaded_files
        paths = @repository.files_at(@commit) or return nil
        carriers = paths.select { Data::CandidateFilesFound.conventional?(it) }
        LoadedFiles.of_texts(carriers.map { [it, text(it)] }, hooks: HookCommands.new({}))
      end

      # The skills the project shipped in its plugin at the commit, as now; nil when git does not have the commit.
      #: () -> ShippedSkillDescriptions?
      def shipped_skill_descriptions
        paths = @repository.files_at(@commit) or return nil
        ShippedSkillDescriptions.new(paths.grep(ShippedSkillDescriptions::SKILL_FILE).map { [it, text(it)] })
      end

      # The lines of the member at locator in its file at the commit, or nil when the commit lacks the file or the
      # locator finds nothing in its text there, as after a move; any other refusal still refuses.
      #: (Locator) -> Array[String]?
      def lines(locator)
        path = locator.path
        found = text(path) or return nil
        MemberFile.for(path: path, text: found).lines_of(locator)
      rescue Error => e
        raise unless MemberFile::PLACEMENT_REFUSALS.include?(e.payload.fetch("code"))

        nil
      end

      # Each member's id and the hash of its text at the commit, or nil when the commit lacks a member's file or the
      # member's place in it, since an audit's base needs every member.
      #: (PrincipleMembers) -> Hash[String, String]?
      def hashes(members)
        members.to_h { |member| [member.id, hash_of(member) || (return nil)] }
      end

      # The hash of member's text at the commit, or nil when the commit lacks its file or its place in it, as a
      # member's history walks commits where an earlier placement may no longer be found.
      #: (Member) -> String?
      def hash_of(member)
        committed = text(member.path) or return nil
        MemberFile.for(path: member.path, text: committed).locate(member.locator).sha256
      rescue Error
        nil
      end
    end
  end
end
