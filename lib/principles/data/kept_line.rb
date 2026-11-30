# typed: strict
# frozen_string_literal: true

module Principles
  # Every file and process this tool reads or writes. data/CLAUDE.md owns the boundary.
  module Data
    # One line of a captured request's string that holds a pattern, as the scan keeps it: the request, the JSON path
    # of the string, the role of the message it sits in, if any, and the line as DecodedLeaf#holding gives it, its
    # segment, its text and the byte in the string it starts at. A plain class, not ::Data.define, since Sorbet's
    # strict level needs a signature for each reader, which ::Data.define's lack.
    class KeptLine
      #: (String, String, String?, [String, String, Integer]) -> void
      def initialize(request, path, role, line)
        @request = request
        @path = path
        @role = role
        @segment = line[0] #: String
        @text = line[1] #: String
        @offset = line[2] #: Integer
        freeze
      end

      #: String
      attr_reader :request, :path, :segment, :text

      #: Integer
      attr_reader :offset

      # The role of the message it sits in, such as system or user, or nil outside a message or for a role that is not
      # a string.
      #: String?
      attr_reader :role

      # The place it was kept in, a request, path and segment, which a member's lines are counted by.
      #: () -> [String, String, String]
      def place = [@request, @path, @segment]
    end
  end
end
