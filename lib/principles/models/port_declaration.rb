# typed: strict
# frozen_string_literal: true

require_relative "../data/schema_check"
require_relative "../error"
require_relative "../prose_list"
require_relative "principle_members"
require_relative "principle_package"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # What the agent says a port did with each kind of place its package names: the members it was placed in, or why it
    # was left out; and each file or folder the port did not cover. Every fault is named at once, since each refusal
    # costs the agent another run.
    class PortDeclaration
      # One option's answers, each two parts joined by separator, as usage shows.
      class Answers
        #: (String, String, String, Array[String]) -> void
        def initialize(flag, usage, separator, texts)
          @flag = flag
          @usage = usage
          @separator = separator
          @texts = texts
          freeze
        end

        # The two parts of each answer that has both, cut at the first separator.
        #: () -> Array[[String, String]]
        def pairs = @texts.filter_map { parts(it) }

        #: () -> Array[String]
        def malformed = @texts.reject { parts(it) }.map { "#{@flag} #{it} is not #{@usage}" }

        private

        #: (String) -> [String, String]?
        def parts(text)
          before, _, after = text.partition(@separator).map(&:strip)
          [before.to_s, after.to_s] unless before.to_s.empty? || after.to_s.empty?
        end
      end

      # given holds what each option was given, under placed, left_out and not_covered; members are the principle's;
      # held gives a path the project holds as it is inside it, or nil for any other.
      #: (PrinciplePackage, Hash[String, untyped], members: PrincipleMembers, held: ^(String) -> String?) -> void
      def initialize(package, given, members:, held:)
        @package = package
        @members = members
        @held = held
        @placed = Answers.new("--placed", "KIND=MEMBER", "=", given.fetch("placed", [])) #: Answers
        @left_out = Answers.new("--left-out", '"KIND: REASON"', ": ",
                                given.fetch("left_out", [])) #: Answers
        @not_covered = Answers.new("--not-covered", '"PATH: REASON"', ": ",
                                   given.fetch("not_covered", [])) #: Answers
        freeze
      end

      # The entry the map keeps under the package's id, refused unless every kind is accounted for and every member and
      # path is there. A member is kept by its key, which a move leaves as it was.
      #: () -> Hash[String, untyped]
      def entry
        refuse(faults)
        { "version" => @package.version, "publisher" => @package.publisher, "placed" => placed_keys, **reasons,
          "not_covered" => @not_covered.pairs.map { |path, why| { "path" => @held.call(path), "reason" => why } } }
      end

      private

      #: () -> Array[String]
      def faults
        [@placed, @left_out, @not_covered].flat_map(&:malformed) + unknown_kinds + unknown_members +
          @package.kind_ids.filter_map { unaccounted(it) } + paths_not_held + unprintable
      end

      # Each reason as given, beside the kind or path it is for; a kind with the name its package gives it, since an
      # audit that asks of it later may not have the package.
      #: () -> Hash[String, Array[Hash[String, String]]]
      def reasons
        { "left_out" => @left_out.pairs.map { |kind, why| { **named(kind), "reason" => why } },
          "not_covered" => @not_covered.pairs.map { |path, why| { "path" => path, "reason" => why } } }
      end

      #: (String) -> Hash[String, String]
      def named(kind) = { "kind" => kind, "name" => @package.kind_name(kind) }.compact

      # The keys of the members each kind was placed in, in the package's order.
      #: () -> Hash[String, Array[String]]
      def placed_keys
        by_kind = @placed.pairs.group_by(&:first)
        @package.kind_ids.select { by_kind.key?(it) }.to_h do |kind|
          [kind, by_kind.fetch(kind).map { |_, member_id| @members.found(member_id).key }.uniq]
        end
      end

      #: () -> Array[String]
      def unknown_kinds
        (kinds(@placed) + kinds(@left_out)).uniq.reject { @package.kind_ids.include?(it) }.map do |kind|
          "#{kind} is not a kind of place in #{@package.id}; its kinds: #{ProseList.new(@package.kind_ids)}"
        end
      end

      #: () -> Array[String]
      def unknown_members
        @placed.pairs.map(&:last).uniq.reject { @members.taken?(it) }.map { @members.unknown(it).message }
      end

      # What is wrong with how kind is accounted for, or nil when it is placed, or left out once.
      #: (String) -> String?
      def unaccounted(kind)
        case [kinds(@placed).include?(kind), kinds(@left_out).count(kind)]
        in [false, 0]
          "#{kind} is neither placed nor left out: give --placed #{kind}=MEMBER, or --left-out \"#{kind}: REASON\""
        in [true, 1..] then "#{kind} is both placed and left out: give one"
        in [_, 2..] then "#{kind} is left out twice: give one reason"
        else nil
        end
      end

      #: (Answers) -> Array[String]
      def kinds(answers) = answers.pairs.map(&:first)

      #: () -> Array[String]
      def paths_not_held
        @not_covered.pairs.map(&:first).reject { @held.call(it) }.map do |path|
          "#{path} is not a file or folder in this project, whose root would say nothing: name what was not covered"
        end
      end

      # Each reason the map's schema refuses, named by the kind or path it is for.
      #: () -> Array[String]
      def unprintable
        refused_by_the_schema.map do |problem|
          field, index = problem.fetch("pointer").split("/").last(3)
          answer = reasons.fetch(field.to_s).fetch(index.to_i)
          "the reason for #{answer["kind"] || answer["path"]} #{problem.fetch("problem")}"
        end
      end

      #: () -> Array[Hash[String, String]]
      def refused_by_the_schema
        entry = { "version" => @package.version, "publisher" => @package.publisher, "placed" => {}, **reasons }
        Data::SchemaCheck.new("member-map").only(["sources"]).problems("sources" => { @package.id => entry })
      end

      #: (Array[String]) -> void
      def refuse(problems)
        return if problems.empty?

        raise Error.new("invalid_source", "This record of the port of #{@package.id} is not whole: see problems",
                        "Give the whole add-source again, each problem listed put right. Nothing was recorded.\n" \
                        "To see each member's id: #{Error::EXECUTABLE} show-principle #{@members.principle_id} --lines")
                   .including("problems" => problems)
      end
    end
  end
end
