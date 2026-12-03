# typed: strict
# frozen_string_literal: true

require "open3"

module Principles
  # Every file and process this tool reads or writes. data/CLAUDE.md owns the boundary.
  module Data
    # The command line of each process a process descends from, as ps gives it, the parent first: how the host that
    # runs a hook was launched, read without opening anything the host wrote. Nil when ps cannot be run or cannot see
    # the process, as in a sandbox, since then nothing is known of the launch.
    class ProcessAncestry
      # More ancestors than any launch has, so a ps that reports a loop cannot hold the run.
      DEEPEST = 64

      #: (Integer, ?lister: String) -> void
      def initialize(pid, lister: "ps")
        @pid = pid
        @lister = lister
        freeze
      end

      #: () -> Array[String]?
      def command_lines
        parent = read(@pid)&.last or return
        lines = [] #: Array[String]
        DEEPEST.times do
          break if parent <= 1

          line, up = read(parent)
          break unless line && up

          lines << line
          parent = up
        end
        lines
      end

      private

      # pid's command line and its parent's pid, or nil when ps cannot give them.
      #: (Integer) -> [String, Integer]?
      def read(pid)
        out, status = Open3.capture2(@lister, "-o", "ppid=,args=", "-p", pid.to_s, err: File::NULL)
        parent, line = out.strip.split(/\s+/, 2)
        [line.to_s, Integer(parent.to_s)] if status.success? && parent
      rescue SystemCallError, ArgumentError
        nil
      end
    end
  end
end
