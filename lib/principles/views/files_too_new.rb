# typed: strict
# frozen_string_literal: true

module Principles
  # What this tool prints, from plain values a controller hands it. views/CLAUDE.md owns the boundary.
  module Views
    # What a copy of principles is too old to do with the files a later copy wrote, worded for one file or several.
    class FilesTooNew
      # What the copy cannot do, and the release that can, when a file names one.
      #: String
      attr_reader :undone

      # What the files need, as a clause that follows this copy's version; empty when they do not say.
      #: String
      attr_reader :needed

      # undone is what the copy cannot do, such as "read this map", to several files or to one; release is the first
      # that can, or nil when no file says.
      #: (String, several: bool, ?release: String?) -> void
      def initialize(undone, several:, release: nil)
        @undone = "#{undone}#{", which #{several ? "need" : "needs"} #{release} or later" if release}" #: String
        @needed = release ? ", and #{release} or later is needed" : "" #: String
        @several = several
        freeze
      end

      # These files and others, as one thing this copy is too old for.
      #: (FilesTooNew) -> FilesTooNew
      def and(others) = FilesTooNew.new("#{@undone} and #{others.undone}", several: true)

      #: () -> String
      def undamaged
        @several ? "The files are not damaged; do not edit them." : "The file is not damaged; do not edit it."
      end

      # What to have the user ask when no newer release is to be had, since the files name no version their writer runs,
      # and an agent must not message their teammate on its own.
      #: () -> String
      def ask_the_writer
        "have them ask the #{@several ? "files'" : "file's"} last writer which version they run, and whether it is " \
          "published."
      end
    end
  end
end
