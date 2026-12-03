# typed: strict
# frozen_string_literal: true

module Principles
  # The domain logic, and the mediation of persistence. models/CLAUDE.md owns the boundary.
  module Models
    # The commit that last changed a member's text, rather than its file: the newest commit touching the file whose
    # version holds the text when the version before it does not. A logged session shows only the text it loaded, so
    # an audit sets this beside when the newest captured session began.
    class TextLastChanged
      # text is the member's text now.
      #: (String) -> void
      def initialize(text)
        @text = text
        freeze
      end

      # Of commits, each touching the file on HEAD's first-parent line, newest first, as commits_touching gives them,
      # the one that brought the text in, given the file's text at each by its sha; nil when the newest lacks it, as
      # when it is edited and not yet committed, or when none touched the file. Between two commits touching the file
      # none changed it, so the older one's text is the file before the newer. It reads back only as far as it must.
      #: (Array[Hash[String, String]]) { (String) -> String? } -> Hash[String, String]?
      def among(commits, &text_at)
        holds = commits.lazy.map { text_at.call(it.fetch("sha")).to_s.include?(@text) }
        return unless holds.first

        index = holds.with_index.find { |held, _| !held }&.last
        commits.fetch((index || commits.size) - 1)
      end
    end
  end
end
