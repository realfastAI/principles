# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The files a shell command names as ones it writes, as a Bash call's PreToolUse hook reads its command: each
    # redirect's target, each file tee appends or writes, the destination cp or mv names, and each word sed -i or
    # ruby -i is given, of which only a file can be a carrier. A file a script works out for itself is not named, so
    # it is not seen; nor is a redirect quoted as text, or a directory destination.
    class ShellCommandWrites
      # One token of a command: a redirect into another stream, which is passed over, a redirect into a file, what
      # separates one simple command from the next, a word with its quoting, or any other character, passed over.
      TOKEN = /(\d*>&\d*-?)|(&>>?|\d*>>?\|?)|([|&;()\n]+)|
               ((?:[^\s'"\\|;&<>()]|\\.|'[^']*'|"(?:[^"\\]|\\.)*")+)|\S/mx #: Regexp

      # The switch that has sed, or ruby, edit its files in place, alone or after switches that take no argument.
      IN_PLACE = { "sed" => /\A(?:-[Enrsuz]*i|--in-place)/, "ruby" => /\A-[pnlaws]*i/ }.freeze #: Hash[String, Regexp]

      # A word's pieces: single-quoted, double-quoted, escaped or plain, whose quoting the shell removes.
      PIECE = /'([^']*)'|"((?:[^"\\]|\\.)*)"|\\(.)|([^'"\\]+)/m #: Regexp

      # The paths named, as written: relative to the folder the command runs in, unless they start with /.
      #: Array[String]
      attr_reader :paths

      #: (String) -> void
      def initialize(command)
        @targets = [] #: Array[String]
        @commands = [[]] #: Array[Array[String]]
        read(command)
        @paths = [*@targets, *@commands.flat_map { written_by(it) }].freeze #: Array[String]
        freeze
      end

      private

      # Sorts each word into a redirect's target or the simple command it belongs to.
      #: (String) -> void
      def read(command)
        tokens = command.scan(TOKEN) #: as Array[[String?, String?, String?, String?]]
        after_redirect = false #: bool
        tokens.each do |_, redirect, separator, word|
          @commands << [] if separator
          (after_redirect ? @targets : @commands.last.to_a) << unquoted(word) if word
          after_redirect = !redirect.nil?
        end
      end

      # The files one simple command's words name as written: every file tee is given, the last file cp or mv is,
      # and every word sed or ruby is given when told to edit in place.
      #: (Array[String]) -> Array[String]
      def written_by(words)
        name, *arguments = words
        files = arguments.reject { it.start_with?("-") }
        case name
        when "tee" then files
        when "cp", "mv" then files.drop(1).last(1)
        when "sed", "ruby" then arguments.any? { IN_PLACE.fetch(name.to_s).match?(it) } ? files : []
        else []
        end
      end

      #: (String) -> String
      def unquoted(word)
        pieces = word.scan(PIECE) #: as Array[[String?, String?, String?, String?]]
        pieces.map { |single, double, escaped, plain| single || double&.gsub(/\\(.)/m, '\1') || escaped || plain }.join
      end
    end
  end
end
