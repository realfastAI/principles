# typed: strict
# frozen_string_literal: true

require_relative "git_command"

module Principles
  # Every file and process this tool reads or writes. data/CLAUDE.md owns the boundary.
  module Data
    # Each commit that changed one file, as git follows it back across its moves, for Repository. git finds a move by
    # how alike the file is on each side, so a move that also rewrote most of it ends the history there.
    #
    # git log --follow cannot use a commit-graph's changed-path filters, and on a long history it cost seconds.
    # So a plain log walks each path, and only at a commit that adds it does git look, as --follow would, for a file
    # it was moved or copied from, whose walk goes on from that commit's parent. --follow swaps its one path for the
    # whole walk, so where a move sits on one side of a merge and the old path changed on the other, it can list
    # commits this leaves out.
    class FollowedVersions
      # What git prints before each commit's sha, which no path relative to the project starts with.
      MARK = "@" #: String

      #: (GitCommand) -> void
      def initialize(git)
        @git = git
        freeze
      end

      # Each commit that changed path, newest first, as {"sha", "path"}: its full sha and the path, relative to the
      # project, the file had there. None outside git or when git fails; a merge commit, which names no path, is
      # left out.
      #: (String) -> Array[Hash[String, String]]
      def of(path)
        versions = [] #: Array[Hash[String, String]]
        step = ["HEAD", path] #: [String, String]?
        while step
          walked, step = walk(*step)
          return [] unless walked

          versions.concat(walked)
        end
        versions
      end

      private

      # The versions of path from the commit from back, up to and with the commit that moved or copied it there from
      # another path, where git is stopped, since it would walk on to the root, and that commit's parent with that
      # path; nil when git fails, and so of gives none rather than a history cut short.
      #: (String, String) -> [Array[Hash[String, String]]?, [String, String]?]
      def walk(from, path)
        versions = [] #: Array[Hash[String, String]]
        sha = nil #: String?
        moved = nil #: [String, String]?
        ok = @git.read_until(["log", "--full-history", "--no-renames", "--name-status", "--relative",
                              "--format=#{MARK}%H", from, "--", path]) do |line|
          sha, moved = read(line.force_encoding("UTF-8").chomp, sha, path, versions)
          !moved.nil?
        end
        ok ? [versions, moved] : [nil, nil]
      end

      # Reads one line of a walk of path: a commit's sha, which it gives as the commit being read, or the status and
      # path git names for the commit sha, which it adds to versions, with the commit's parent and the path it was
      # moved or copied from, if it was.
      #: (String, String?, String, Array[Hash[String, String]]) -> [String?, [String, String]?]
      def read(line, sha, path, versions)
        return [line.delete_prefix(MARK), nil] if line.start_with?(MARK)

        status, named = line.split("\t", 2)
        return [sha, nil] unless sha && named

        versions << { "sha" => sha, "path" => named }
        source = moved_from(sha, path) if status == "A"
        [sha, source && ["#{sha}^", source]]
      end

      # The path sha moved or copied path from, as git log --follow finds it at that one commit; nil for none.
      #: (String, String) -> String?
      def moved_from(sha, path)
        output, ok = @git.run(["log", "--max-count=1", "--follow", "--name-status", "--relative", "--format=", sha,
                               "--", path])
        status, source = output.force_encoding("UTF-8").split("\n").find { !it.empty? }.to_s.split("\t")
        source if ok && status.to_s.match?(/\A[RC]/)
      end
    end
  end
end
