# typed: strict
# frozen_string_literal: true

require_relative "member_loads"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The files a principle's members load, each once however many of its members it holds, since every member's loads
    # gives its whole file's size and summing members counts a shared file once per member. Only session start loads
    # its files together, so only those are totalled; a file that loads on files, on invocation or on delegation loads
    # apart from the rest. A file that cannot be read has no size and is not totalled.
    class LoadedFiles
      # The files members load, each read whole once, as files hold it.
      #: (Data::ProjectFiles, PrincipleMembers, hooks: HookCommands) -> LoadedFiles
      def self.read(files, members, hooks:)
        new(members.paths.to_h { |path| [path, MemberLoads.of_file(files, path, hooks: hooks)] })
      end

      # The files given by path with their text, or nil when it cannot be read; a path given twice is one file.
      #: (Array[[String, String?]], hooks: HookCommands) -> LoadedFiles
      def self.of_texts(texts, hooks:)
        new(texts.to_h { |path, text| [path, MemberLoads.new(Locator.new("path" => path), text, hooks: hooks)] })
      end

      # loads holds each file's whole-file MemberLoads by path.
      #: (Hash[String, MemberLoads]) -> void
      def initialize(loads)
        @loads = loads.select { |_path, file| file.carried? } #: Hash[String, MemberLoads]
        freeze
      end

      # The aggregate's derivation basis, files_loaded and session_start_total, empty lists/totals omitted.
      #: () -> Hash[String, untyped]
      def to_h
        return {} if @loads.empty?

        total = session_start_total
        { "loading_basis" => MemberLoads::BASIS.dup,
          "files_loaded" => @loads.map { |path, file| { "path" => path }.merge(file.claude_code) },
          **(total ? { "session_start_total" => total } : {}) }
      end

      # Each file that loads into every session, by path, sorted, with the bytes that load: the whole file, or its
      # skill's or agent's description; and their total. Each path counts once, however often it was given.
      #: () -> Hash[String, untyped]
      def always_loaded
        carriers = @loads.sort.filter_map { |path, file| always_loaded_carrier(path, file) }
        { "total" => carriers.sum { it.fetch("bytes") }, "carriers" => carriers }
      end

      private

      # path's bytes in every session, whole or by its description, or nil when it loads at no session start or
      # cannot be read.
      #: (String, MemberLoads) -> Hash[String, untyped]?
      def always_loaded_carrier(path, file)
        whole = file.size["file_bytes"] if file.at_session_start?
        return { "path" => path, "loads" => "whole_file", "bytes" => whole } if whole

        description = file.description_at_start["description_bytes"]
        { "path" => path, "loads" => "description", "bytes" => description } if description
      end

      # The files that load whole at session start and their summed size, beside the descriptions that load at start
      # while their bodies wait; each left out when there is none, and nil when there is neither.
      #: () -> Hash[String, untyped]?
      def session_start_total
        files = summed(@loads.values.select(&:at_session_start?).map(&:size), "files", MemberLoads::FILE_SIZE_FIELDS)
        descriptions = summed(@loads.values.map(&:description_at_start), "count", MemberLoads::DESCRIPTION_SIZE_FIELDS)
        total = files.merge(descriptions.empty? ? {} : { "descriptions" => descriptions })
        total unless total.empty?
      end

      # How many of sizes were measured, under counted, and their sum under each of fields; empty when none was.
      #: (Array[Hash[String, Integer]], String, [String, String]) -> Hash[String, Integer]
      def summed(sizes, counted, fields)
        measured = sizes.reject(&:empty?)
        return {} if measured.empty?

        { counted => measured.size }.merge(fields.to_h { |field| [field, measured.sum { it.fetch(field) }] })
      end
    end
  end
end
