# typed: strict
# frozen_string_literal: true

require_relative "../error"
require_relative "member_file"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # A place in an agent's answer: its JSON pointer, and whose part of the answer it is, such as "Finding F1".
    # A refusal about what sits there names both, so the agent can find the one pointer to repair.
    class AnswerPlace
      # What a pointer in an answer may do instead of quoting exactly a passage its file does not hold.
      ELSEWHERE = " Or point it at text the file holds."
      # What a pointer gives where its query, or its heading, finds no place in its file.
      INSTEAD_OF_QUERY = "Quote the passage's opening text as starting_at in place of query, or give the path alone " \
                         "for the whole file."
      INSTEAD_OF_HEADING = INSTEAD_OF_QUERY.sub("query", "heading").freeze #: String
      # What a repair of the query that evidence can make as it stands is followed by, for text no field holds.
      OR_QUOTE = " Or quote the passage's opening text as starting_at in place of query."
      # How to repair a pointer in its own fields, by the code of the refusal that placing it met, for each refusal
      # whose own repair names an option of the command that maps a member by the same rules, or an edit to the file.
      FIELD_REPAIRS = { "query_needs_frontmatter" => INSTEAD_OF_QUERY, "section_needs_markdown" => INSTEAD_OF_HEADING,
                        "unsupported_frontmatter" => INSTEAD_OF_QUERY,
                        "duplicate_frontmatter_key" => INSTEAD_OF_QUERY,
                        "query_with_other_locators" => "Give query alone, or heading and starting_at without it.",
                        "passage_end_not_found" => "Quote the passage's closing text as ending_at, exactly as the " \
                                                   "file has it after starting_at." }
                      .freeze #: Hash[String, String]
      # What a pointer may do beside a refusal's repair, by its code.
      ALSO = { **MemberFile::QUOTE_NOT_FOUND.to_h { [it, ELSEWHERE] },
        "unsupported_query" => OR_QUOTE, "field_not_found" => OR_QUOTE }.freeze #: Hash[String, String]
      # What is wrong with a pointer, where the refusal's own words name the command's options too.
      FIELD_PROBLEMS = { "query_with_other_locators" => "query names a whole field, so it takes no heading or " \
                                                        "starting_at" }.freeze #: Hash[String, String]

      #: String
      attr_reader :pointer

      # Whose part of the answer it is, such as "Finding F1".
      #: String
      attr_reader :subject

      # The place of the member assessment at index in an answer, which names the member it assesses.
      #: (Integer, untyped) -> AnswerPlace
      def self.member_assessment(index, member_id) = new("/member_assessments/#{index}", "Member #{member_id}")

      #: (String, String) -> void
      def initialize(pointer, subject)
        @pointer = pointer
        @subject = subject
        freeze
      end

      # The place of name, a key or an index, inside this one, with the same subject.
      #: (String | Integer) -> AnswerPlace
      def child(name) = AnswerPlace.new("#{@pointer}/#{name}", @subject)

      # error, a refusal about what sits here, saying whose it is and where, as a malformed answer's fields do, and
      # naming the answer's own fields.
      #: (Error) -> Error
      def refusal(error)
        payload = error.payload
        code = payload.fetch("code")
        message = FIELD_PROBLEMS.fetch(code, payload.fetch("message"))
        Error.new(code, "#{@subject}: #{message}", repair(payload))
             .including(payload.except("message", "repair"))
             .including("fields" => [{ "pointer" => @pointer, "problem" => message }])
      end

      private

      #: (Hash[String, untyped]) -> String
      def repair(payload)
        code = payload.fetch("code")
        repair = FIELD_REPAIRS.fetch(code, payload.fetch("repair"))
        # A query's grammar offers wildcards and filters, none of which names a field of a file.
        repair = FrontmatterFields::ONE_FIELD if repair == JsonPathQuery::GRAMMAR
        "#{repair}#{ALSO[code]}"
      end
    end
  end
end
