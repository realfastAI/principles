# typed: strict
# frozen_string_literal: true

require_relative "command"
require_relative "../models/member"
require_relative "../views/principle_read_result"

module Principles
  # Each runs one command: reads models, applies their rules and prints through a view.
  # controllers/CLAUDE.md owns the boundary.
  module Controllers
    # show-principle --member: the one member it names, which Inventory hands over, where it is now, how fresh against
    # the last audit, and the last judgements the last completed audit's record keeps of it.
    class OneMemberShown < Command
      # The member of principle with member_id, where it is now, how fresh against the last audit, and the last
      # judgements the last completed audit's record keeps of it: its assessment and the last acknowledgement since.
      #: (Models::Principle, String) -> Hash[String, untyped]
      def shown(principle, member_id)
        member = principle.member(member_id)
        audit = @audit_records.find(principle.id)
        now = fresh(member, audit&.members&.hashes || Models::RecordedHashes::NONE)
        span = now.fetch("snapshot", {}).slice("first_line", "last_line")
        Views::PrincipleReadResult.new(invocation)
                                  .one_member(principle.id, { "id" => member_id, **member, **span,
                                                              **now.except("snapshot") },
                                              *judgements(audit, Models::Member.new(member).key))
      end

      private

      # The assessment the last completed audit in audit kept for the member known by key, and the last
      # acknowledgement made of it since, each none when the record keeps none.
      #: (Models::AuditRecord?, String) -> [Hash[String, untyped]?, Hash[String, untyped]?]
      def judgements(audit, key)
        completed = audit&.last_completed or return [nil, nil]
        [completed.members.recorded(key)&.assessment, completed.members.acknowledgements_for(key).last]
      end
    end
  end
end
