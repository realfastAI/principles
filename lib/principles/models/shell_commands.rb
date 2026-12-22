# typed: strict
# frozen_string_literal: true

require "strscan"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # Each command a shell text runs, as its words with their quotes gone, in the order written: those on either side
    # of a separator, a pipe or a subshell, and those substituted inside a word. It reads enough of the shell to tell a
    # command from a quoted text, a comment or a here-document that only names one, not every form a shell takes.
    class ShellCommands
      # What ends one command and starts the next: a separator, a pipe, a subshell or a command substitution.
      SEPARATOR = /&&|\|\||\$\(|[;|&\n()`]/ #: Regexp

      # What stands between two words: blanks, a line continued, or a redirection, whose target is left as a word.
      BETWEEN_WORDS = /(?:[ \t\r]|\\\n|&>>?|(?!<<[^<])[<>]+(?:&\d?)?)+/ #: Regexp

      # A quoted or escaped piece of a word.
      SINGLE_QUOTED = /'([^']*)'/ #: Regexp
      DOUBLE_QUOTED = /"((?:\\.|[^"\\])*)"/m #: Regexp
      ESCAPED = /\\(.)/ #: Regexp

      # A piece of a word that stands as itself; a lone quote or dollar is one too.
      PLAIN = /[^\s\\'"`;|&()<>$]+|./m #: Regexp

      # A here-document's opening, with the word that ends it.
      HERE_DOCUMENT = /<<-?[ \t]*(['"]?)([\w-]+)\1/ #: Regexp

      # What a double-quoted text substitutes the output of a command for.
      SUBSTITUTED = /(?<!\\)(?:\$\(|`)(.*)/m #: Regexp

      # Each command text runs, as its words.
      #: (String) -> Array[Array[String]]
      def self.in(text) = new(text).commands

      #: (String) -> void
      def initialize(text)
        @scanner = StringScanner.new(text) #: StringScanner
        @commands = [] #: Array[Array[String]]
        @words = [] #: Array[String]
        @word = nil #: String?
        @here_ends = [] #: Array[String]
      end

      #: () -> Array[Array[String]]
      def commands
        take_next until @scanner.eos?
        end_command
        @commands
      end

      private

      #: () -> void
      def take_next
        return if @word.nil? && @scanner.skip(/#[^\n]*/)
        return here_document if @scanner.skip(HERE_DOCUMENT)
        return end_word if @scanner.skip(BETWEEN_WORDS)

        separator = @scanner.scan(SEPARATOR)
        return @word = "#{@word}#{piece}" unless separator

        end_command
        pass_here_documents if separator == "\n"
      end

      # The next piece of a word, its quotes gone, once each command it substitutes is taken.
      #: () -> String
      def piece
        return @scanner[1].to_s if @scanner.skip(SINGLE_QUOTED) || @scanner.skip(ESCAPED)
        return @scanner.scan(PLAIN).to_s unless @scanner.skip(DOUBLE_QUOTED)

        quoted = @scanner[1].to_s
        substituted = quoted[SUBSTITUTED, 1]
        @commands.concat(ShellCommands.in(substituted)) if substituted
        quoted
      end

      #: () -> void
      def end_word
        word = @word
        @words << word if word
        @word = nil
      end

      #: () -> void
      def end_command
        end_word
        @commands << @words if @words.any?
        @words = []
      end

      #: () -> void
      def here_document
        end_word
        @here_ends << @scanner[2].to_s
      end

      # Passes the text of each here-document opened on the line just ended, which no shell runs.
      #: () -> void
      def pass_here_documents
        @here_ends.each { @scanner.skip(/.*?^\t*#{Regexp.escape(it)}$/m) }
        @here_ends = []
      end
    end
  end
end
