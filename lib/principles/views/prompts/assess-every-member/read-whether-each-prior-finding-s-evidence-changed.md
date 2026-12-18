Each item of a prior finding's `evidence` carries `changed_since_last_audit`: whether the text it points at reads
otherwise now than at %{commit}, the commit the audit that last raised or kept the finding was based on. It is also
true when the item cannot be found then or now. False says only that those lines read the same, so less needs
reading again: a member's other lines, as `members_since` shows, or text elsewhere may still have resolved the
finding, and whether it still holds is yours to judge. A file outside the map may have differed from that commit
when that audit read it.
