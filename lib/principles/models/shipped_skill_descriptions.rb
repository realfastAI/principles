# typed: strict
# frozen_string_literal: true

require_relative "skill_loads"

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The skills a project ships in its plugin, each with the bytes of what the skill listing loads of it in every
    # session of the plugin's users, as SkillLoads reads it; a skill only a person invokes lists nothing and is left
    # out, and one that cannot be read is left out too.
    class ShippedSkillDescriptions
      # A shipped skill's own file, as a glob over the project's files and as a pattern over a commit's paths.
      GLOB = "plugin/skills/*/SKILL.md" #: String
      SKILL_FILE = %r{\Aplugin/skills/[^/]+/SKILL\.md\z} #: Regexp

      # texts holds each shipped skill's file by path, with its text, or nil when it cannot be read.
      #: (Array[[String, String?]]) -> void
      def initialize(texts)
        @shipped = !texts.empty? #: bool
        @skills = texts.sort.filter_map do |path, text|
          description = SkillLoads.new(path, text).description_text or next
          { "path" => path, "bytes" => description.bytesize }
        end #: Array[Hash[String, untyped]]
        freeze
      end

      # The bytes the listing loads of every shipped skill together.
      #: () -> Integer
      def total = @skills.sum { it.fetch("bytes") }

      # The total and each skill whose description loads, by path, sorted; nil when the project ships no skill.
      #: () -> Hash[String, untyped]?
      def listed
        { "total" => total, "skills" => @skills } if @shipped
      end
    end
  end
end
