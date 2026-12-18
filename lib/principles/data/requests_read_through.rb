# typed: strict
# frozen_string_literal: true

require "tempfile"
require_relative "file_batches"

module Principles
  # Every file and process this tool reads or writes. data/CLAUDE.md owns the boundary.
  module Data
    # The request files in a requests folder as one jq program reads them: the lines it prints for those it reads
    # through, and those it cannot, which a scan leaves out of every read rather than read in part, each with a fixed
    # reason code, never jq's message, which can quote a value from the request.
    class RequestsReadThrough
      # program is the jq program, printing raw lines, that a file must run through to be read.
      #: (String, String) -> void
      def initialize(requests, program)
        @requests = requests
        @program = program
        freeze
      end

      # The lines program printed for each of files it read through, and each it stopped at, with its reason:
      # not_whole_json for one that is not whole JSON, such as one a host left truncated, and not_decoded for whole
      # JSON it stops at, such as a list. One jq run reads a batch, and a run that fails is halved until each failing
      # file is alone, so a few bad files among thousands cost a few dozen runs, not one a file; a failed run's lines
      # are dropped, as jq may have printed some for a file before the one it stopped at. A file deleted since files
      # were listed, as a prune deletes it, is left out of both, its run made again without it.
      #: (Array[String]) -> [Array[String], Array[Hash[String, String]]]
      def of(files)
        lines = [] #: Array[String]
        failing = FileBatches.new.of(files).flat_map { read(it, lines) }
        [lines, failing.map { { "request" => it, "reason" => reason(it) } }]
      end

      private

      # not_decoded for a file jq reads through as JSON with a program that reads nothing of it, else not_whole_json.
      #: (String) -> String
      def reason(file) = ran("empty", [file]).nil? ? "not_whole_json" : "not_decoded"

      # Each of files program stops at alone, adding the lines of each run that succeeds to lines.
      #: (Array[String], Array[String]) -> Array[String]
      def read(files, lines)
        printed = ran(@program, files)
        if printed
          lines.concat(printed)
          return []
        end
        here = files.select { File.exist?(File.join(@requests, it)) }
        return here.empty? ? [] : read(here, lines) if here.size < files.size
        return files if files.one?

        files.each_slice((files.size + 1) / 2).flat_map { read(it, lines) }
      end

      # The lines jq printed running program through every one of files, or nil if it failed. jq's exit status tells
      # only whether the last file failed, so an error it wrote for any other file fails it too; its words are never
      # kept.
      #: (String, Array[String]) -> Array[String]?
      def ran(program, files)
        Tempfile.create("principles-read-errors") do |errors|
          printed = IO.popen(["jq", "-r", program, *files], chdir: @requests, err: errors.path, &:read).to_s
          printed.lines(chomp: true) if Process.last_status&.success? == true && File.empty?(errors.path)
        end
      end
    end
  end
end
