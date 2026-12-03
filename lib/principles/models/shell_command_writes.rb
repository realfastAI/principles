# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The files a shell command names as ones it writes, as a Bash call's PreToolUse hook reads its command: each
    # redirect's target, each file tee appends or writes, the destination cp or mv names, and each word sed -i,
    # ruby -i or perl -i is given, of which only a file can be a carrier, each command named by its path or alias too,
    # after any variables it is given, and each relative path placed in the folder the cds before it moved to. A file
    # a script works out for itself is not named, so it is not seen; nor is a redirect quoted as text, a directory
    # destination, or a relative path after a cd to a folder the command does not spell out.
    class ShellCommandWrites
      # The folder a command's later relative paths are in: the call's own, one a cd moved to, or one it cannot tell.
      class Folder
        # The call's own folder, where a relative path stays as written.
        #: () -> Folder
        def self.here = new("")

        # path is the folder relative to the call's, or absolute; nil when the command does not tell it.
        #: (String?) -> void
        def initialize(path)
          @path = path
          freeze
        end

        # path placed in this folder: an absolute or empty one as it is, nil when this folder is not known.
        #: (String) -> String?
        def place(path)
          folder = @path
          return path if path.start_with?("/") || path.empty? || folder == ""

          folder && "#{folder}/#{path}"
        end

        # The folder a cd to target moves to from here, or one not known when the command does not spell it out.
        #: (String?) -> Folder
        def moved_to(target) = Folder.new(target && !UNSPELT.match?(target) ? place(target) : nil)
      end

      # One token of a command: a redirect into another stream, which is passed over, a redirect into a file, what
      # separates one simple command from the next, a word with its quoting, or any other character, passed over.
      TOKEN = /(\d*>&\d*-?)|(&>>?|\d*>>?\|?)|([|&;()\n]+)|
               ((?:[^\s'"\\|;&<>()]|\\.|'[^']*'|"(?:[^"\\]|\\.)*")+)|\S/mx #: Regexp

      # A word that sets a variable for the command after it, as LC_ALL=C does.
      ASSIGNMENT = /\A[A-Za-z_][A-Za-z0-9_]*=/ #: Regexp

      # The names a command goes by beside its own, as GNU sed is installed as gsed where sed is BSD's.
      ALIASES = { "gsed" => "sed" }.freeze #: Hash[String, String]

      # The switch that has sed, ruby or perl edit its files in place, alone or after switches that take no argument.
      IN_PLACE = { "sed" => /\A(?:-[Enrsuz]*i|--in-place)/, "ruby" => /\A-[pnlaws]*i/,
                   "perl" => /\A-[pnlaws]*i/ }.freeze #: Hash[String, Regexp]

      # A word's pieces: single-quoted, double-quoted, escaped or plain, whose quoting the shell removes.
      PIECE = /'([^']*)'|"((?:[^"\\]|\\.)*)"|\\(.)|([^'"\\]+)/m #: Regexp

      # A cd folder the command does not spell out: the home folder, the last folder, or one a variable or command
      # works out.
      UNSPELT = /\A(?:-|~)|[$`]/ #: Regexp

      # The paths named, as written: relative to the folder the command runs in, unless they start with /.
      #: Array[String]
      attr_reader :paths

      #: (String) -> void
      def initialize(command)
        @paths = [] #: Array[String]
        @folder = Folder.here #: Folder
        @outer = [] #: Array[Folder]
        read(command)
        @paths.freeze
        freeze
      end

      private

      # Reads each simple command in turn, placing each path it writes by the folder the cds before it moved to.
      #: (String) -> void
      def read(command)
        tokens = command.scan(TOKEN) #: as Array[[String?, String?, String?, String?]]
        words = [] #: Array[String]
        after_redirect = false #: bool
        tokens.each do |_, redirect, separator, word|
          words = finished(words, separator) if separator
          (after_redirect ? place([unquoted(word)]) : words << unquoted(word)) if word
          after_redirect = !redirect.nil?
        end
        finished(words, "")
      end

      # Ends one simple command, then enters or leaves each subshell separator opens or closes, whose cds stay inside
      # it; gives the next command's empty words.
      #: (Array[String], String) -> Array[String]
      def finished(words, separator)
        command, *arguments = words.drop_while { ASSIGNMENT.match?(it) }
        command_name(command) == "cd" ? moved(arguments) : place(written_by(command, arguments))
        separator.each_char { subshell(it) }
        []
      end

      # Enters a subshell at (, keeping the folder outside it, and leaves one at ), back in that folder; a ) that
      # closes none leaves a folder not known.
      #: (String) -> void
      def subshell(char)
        case char
        when "(" then @outer.push(@folder)
        when ")" then @folder = @outer.pop || Folder.new(nil)
        end
      end

      # Follows a cd to the one folder it names, or to an unknown folder when it names none it spells out.
      #: (Array[String]) -> void
      def moved(arguments)
        folders = arguments.reject { it.start_with?("-") && it != "-" }
        @folder = @folder.moved_to(folders.size == 1 ? folders.first : nil)
      end

      # Adds each path, placed by the folder the command is in, leaving out a relative one after an unknown cd.
      #: (Array[String]) -> void
      def place(paths) = @paths.concat(paths.filter_map { @folder.place(it) })

      # The files one simple command's words name as written: every file tee is given, the last file cp or mv is,
      # and every word sed, ruby or perl is given when told to edit in place.
      #: (String?, Array[String]) -> Array[String]
      def written_by(command, arguments)
        files = arguments.reject { it.start_with?("-") }
        case (name = command_name(command))
        when "tee" then files
        when "cp", "mv" then files.drop(1).last(1)
        when *IN_PLACE.keys then arguments.any? { IN_PLACE.fetch(name.to_s).match?(it) } ? files : []
        else []
        end
      end

      # The command a word names, by its last path segment, as /usr/bin/sed is sed, and through ALIASES.
      #: (String?) -> String?
      def command_name(word)
        return nil unless word

        base = word[%r{[^/]*\z}].to_s
        ALIASES.fetch(base, base)
      end

      #: (String) -> String
      def unquoted(word)
        pieces = word.scan(PIECE) #: as Array[[String?, String?, String?, String?]]
        pieces.map { |single, double, escaped, plain| single || double&.gsub(/\\(.)/m, '\1') || escaped || plain }.join
      end
    end
  end
end
