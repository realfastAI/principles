# typed: strict
# frozen_string_literal: true

require_relative "frontmatter_fields"
require_relative "text_size"

module Principles
  module Models
    # The bounded subset of a Pi skill's metadata used for load estimates; never parse project text as YAML.
    class PiSkillText
      #: String?
      attr_reader :name
      #: String?
      attr_reader :error

      #: (String, String) -> void
      def initialize(path, text)
        fields = FrontmatterFields.new(path:, lines: text.lines)
        @name = scalar(fields, "name") || path.split("/")[-2] #: String?
        @description = scalar(fields, "description") #: String?
        @manual = scalar(fields, "['disable-model-invocation']") == "true" #: bool?
        @error = nil #: String?
      rescue Error => e
        @error = e.payload.fetch("code")
      end

      #: () -> bool
      def described? = !@description.to_s.strip.empty?

      #: (bool) -> Hash[String, untyped]
      def description_load(reader)
        return { "when" => "not_loaded" } if @manual || !reader

        { "when" => "session_start", **TextSize.new(@description).under(%w[description_bytes description_tokens]) }
      end

      private

      #: (FrontmatterFields, String) -> String?
      def scalar(fields, key)
        query = key.start_with?("[") ? "$#{key}" : "$.#{key}"
        lines = fields.field_lines(query) or return
        value = lines.first.to_s.split(":", 2).last.to_s.strip
        if lines.length > 1 || value.match?(/\A[>|\[{]/) || value.include?(" #")
          raise Error.new("unsupported_frontmatter", "Cannot estimate this skill metadata.",
                          "Use Pi to check the effective skill.")
        end

        value.match?(/\A(['"]).*\1\z/) ? value[1...-1] : value
      end
    end
  end
end
