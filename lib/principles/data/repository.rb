# typed: strict
# frozen_string_literal: true

require_relative "git_command"
require_relative "verified_head"
require_relative "first_parent_log"
require_relative "working_tree_changes"
require_relative "changes_since"
require_relative "branches_bringing_in"
require_relative "committed_texts"
require_relative "followed_versions"
require_relative "transcript_reading_marker"

module Principles
  # Every file and process this tool reads or writes. data/CLAUDE.md owns the boundary.
  module Data
    # The git repository holding the project, if there is one. This tool only reads it: the commit at HEAD,
    # which paths differ from it, and a file's text at a commit. git's own messages are kept off this tool's
    # output.
    class Repository
      # The revisions this tool hands git: HEAD or a full commit sha (SHA-1 or SHA-256), optionally its first parent.
      # None can be read as an option or a wider revision expression. commit_of alone takes a revision the agent names,
      # which git reads after --end-of-options, and gives back the full sha every other read takes.
      REVISION = /\A(?:HEAD|\h{40}(?:\h{24})?)\^?\z/ #: Regexp

      # The revisions among those that always name one commit: a full sha, optionally its first parent.
      FULL_SHA = /\A\h{40}(?:\h{24})?\^?\z/ #: Regexp

      #: (String) -> void
      def initialize(root)
        @root = root
        @git = GitCommand.new(root) #: GitCommand
        @texts = CommittedTexts.new(root, ->(name) { show(name) }) #: CommittedTexts
        @log = FirstParentLog.new(@git) #: FirstParentLog
        @changes = WorkingTreeChanges.new(@git) #: WorkingTreeChanges
        @since = ChangesSince.new(@git) #: ChangesSince
        @branches = BranchesBringingIn.new(@git) #: BranchesBringingIn
        @followed = FollowedVersions.new(@git) #: FollowedVersions
      end

      # A strict permission snapshot; legacy best-effort readers keep their existing behavior.
      #: () -> VerifiedHead
      def verified_head = VerifiedHead.new(@root)

      # Whether the project is inside a git work tree.
      #: () -> bool
      def inside?
        output, ok = git(["rev-parse", "--is-inside-work-tree"])
        ok && output.strip == "true"
      end

      # The marker saying the person agreed to transcripts being read, in the repository's common git folder;
      # nil outside git, where there is no folder every worktree shares.
      #: () -> TranscriptReadingMarker?
      def transcript_reading_marker
        common, ok = git(["rev-parse", "--path-format=absolute", "--git-common-dir"])
        TranscriptReadingMarker.new(common.strip) if ok && !common.strip.empty?
      end

      # The project's root at its place in the repository's main checkout, which a worktree shares its history with;
      # in the main checkout, or outside git, the project's own root.
      #: () -> String
      def main_checkout_root
        top, = git(["rev-parse", "--path-format=absolute", "--show-toplevel"])
        common, ok = git(["rev-parse", "--path-format=absolute", "--git-common-dir"])
        return @root unless ok

        inside = File.realpath(@root).delete_prefix(File.realpath(top.strip))
        main = File.realpath(File.dirname(common.strip))
        inside.empty? ? main : File.join(main, inside)
      end

      # The full sha of the last commit that changed path, or nil outside git or when no commit has.
      #: (String) -> String?
      def last_commit(path)
        sha, ok = git(["log", "-1", "--format=%H", "--", path])
        ok && !sha.strip.empty? ? sha.strip : nil
      end

      # The full sha of the newest commit on at's first-parent line that changed any of paths, nil when none did. git
      # stops at the first it finds, so this reads no further back than that commit.
      #: (Array[String], at: String) -> String?
      def last_change(paths, at:)
        sha, ok = git(["log", "-1", "--first-parent", "--format=%H", "--end-of-options", revision(at), "--", *paths])
        ok && !sha.strip.empty? ? sha.strip : nil
      end

      # Whether path, relative to the project, is absent from the working tree.
      #: (String) -> bool
      def absent?(path)
        !File.exist?(File.join(@root, path))
      end

      # Each rename git detects between commit and the working tree, as {"from", "to", "similarity"}, with paths
      # relative to the project; none outside git or when commit is not there, as in a shallow clone.
      #: (String) -> Array[Hash[String, untyped]]
      def renames_since(commit) = @since.renames(revision(commit))

      # Each of paths that a local branch's commits not on HEAD bring in, with the branches that do, as
      # BranchesBringingIn reads them.
      #: (Array[String]) -> Hash[String, Array[String]]
      def branches_bringing_in(paths) = @branches.of(paths)

      # The full sha at HEAD, or nil outside git or before the first commit.
      #: () -> String?
      def head
        sha, ok = git(["rev-parse", "--verify", "--quiet", "HEAD"])
        ok && !sha.strip.empty? ? sha.strip : nil
      end

      # The full sha of the commit revision names, as git resolves it, or nil when it names none. The revision is the
      # agent's own, so git reads it after --end-of-options, never as an option.
      #: (String) -> String?
      def commit_of(revision)
        sha, ok = git(["rev-parse", "--verify", "--quiet", "--end-of-options", "#{revision}^{commit}"])
        ok && !sha.strip.empty? ? sha.strip : nil
      end

      # Each path the commits after commit changed, up to HEAD, sorted and relative to the project: added, edited or
      # deleted, and a rename by both its names, since git is asked to detect none. commit is a full sha, as commit_of
      # gives it, so git cannot read it as an option.
      #: (String) -> Array[String]
      def changed_since(commit) = @since.paths(revision(commit))

      # Which of paths, relative to the project, are untracked or ignored, or differ from HEAD in the index
      # or the working tree. Before the first commit, every path does.
      #: (Array[String]) -> Array[String]
      def uncommitted(paths) = @changes.uncommitted(paths, committed: !head.nil?)

      # Which of paths, relative to the project, git does not track and does not ignore.
      #: (Array[String]) -> Array[String]
      def untracked_excluding_ignored(paths) = @changes.untracked_excluding_ignored(paths)

      # Whether git ignores path, relative to the project, a folder ending in "/"; false outside git. check-ignore
      # refuses literal pathspecs, and reads each path as a name, never a glob, without them.
      #: (String) -> bool
      def ignores?(path) = git(["--no-literal-pathspecs", "check-ignore", "-q", "--", path]).last

      # Which of paths, relative to the project, git does not track, ignored or not.
      #: (Array[String]) -> Array[String]
      def untracked_including_ignored(paths) = @changes.untracked_including_ignored(paths)

      # Every path in the project git tracks, as git spells it, sorted, so a path a disk that folds case opens under
      # another spelling can be told apart; none outside git.
      #: () -> Array[String]
      def tracked_files
        output, ok = git(["ls-files", "-z"])
        ok ? output.force_encoding("UTF-8").split("\0").sort : []
      end

      # Every file in the project that differs from HEAD, is gone since it, or is untracked, ignored ones aside,
      # sorted.
      #: () -> Array[String]
      def changed_files = @changes.changed_files(committed: !head.nil?)

      # path's text at commit, frozen, or nil when the commit does not hold it. Text at a full sha never changes, so
      # git is asked for it once; HEAD moves with each commit, so it is asked every time.
      #: (String, String) -> String?
      def text_at(commit, path)
        return read_text_at(commit, path) unless FULL_SHA.match?(commit)

        @texts.text(name_at(commit, path))
      end

      # Every file in the project commit holds, relative to the project, a link as itself, sorted, read in one git call;
      # nil when git does not have the commit.
      #: (String) -> Array[String]?
      def files_at(commit)
        output, ok = git(["ls-tree", "-r", "-z", "--name-only", revision(commit)])
        output.force_encoding("UTF-8").split("\0").sort if ok
      end

      # The commits after commit, up to HEAD, that changed any of paths, newest first, each as its short sha and
      # subject line.
      #: (String, Array[String]) -> Array[Hash[String, String]]
      def commits_since(commit, paths) = @since.commits(revision(commit), paths)

      # Every commit on up_to's first-parent line, HEAD's unless given, that changed any of paths, newest first, each
      # as its full and short sha, subject line, author date and whether it is a root commit ("true" or "false"); none
      # outside git. since leaves out since and every commit before it. The list and each commit are frozen. Between
      # full shas the list never changes, so git is asked for it once, and a refusal, as for a sha the clone lacks, is
      # kept too, since asking again would be refused again; HEAD moves with each commit, so it is asked every time.
      # With limit, only the newest limit of them, git walking no further.
      #: (Array[String], ?since: String?, ?up_to: String, ?limit: Integer?) -> Array[Hash[String, String]]
      def commits_touching(paths, since: nil, up_to: "HEAD", limit: nil)
        range = since ? "#{revision(since)}..#{revision(up_to)}" : revision(up_to)
        @log.touching(range, paths, kept: [since || up_to, up_to].all? { FULL_SHA.match?(it) }, limit:)
      end

      # Each commit that changed path, newest first, with the path the file had there, as FollowedVersions reads them.
      #: (String) -> Array[Hash[String, String]]
      def versions_following(path) = @followed.of(path)

      # Reads the commits on up_to's first-parent line, up_to a full sha, touching each of path_sets in one git log,
      # so commits_touching asks git no more for any of them up to it. Any other up_to is not kept, so nothing is read.
      #: (Array[Array[String]], up_to: String) -> void
      def read_ahead(path_sets, up_to:)
        @log.read_ahead(revision(up_to), path_sets) if FULL_SHA.match?(up_to) && !path_sets.empty?
      end

      private

      #: (String, String) -> String?
      def read_text_at(commit, path) = show(name_at(commit, path))

      # How git names path, relative to the project, at commit.
      #: (String, String) -> String
      def name_at(commit, path) = "#{revision(commit)}:./#{path}"

      #: (String) -> String?
      def show(name)
        text, ok = git(["show", "--end-of-options", name])
        ok ? text.force_encoding("UTF-8").freeze : nil
      end

      # commit, once it is known to be a revision this tool hands git. Answers are checked against their schema
      # first, so reaching here with anything else is a defect in this tool, not a refusal for the agent.
      #: (String) -> String
      def revision(commit)
        raise ArgumentError, "not a revision this tool reads: #{commit.inspect}" unless REVISION.match?(commit)

        commit
      end

      #: (Array[String]) -> [String, bool]
      def git(arguments) = @git.run(arguments)
    end
  end
end
