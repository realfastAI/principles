Use this when a principle's id no longer says what the principle has come to mean, such as after its
description was changed. Mapping it again under a new id would leave its completed audits and open findings
behind; this keeps them.

It writes the map as `.principles/maps/NEW_ID.json`, with ID added to its `former_ids`, and its audit record, if it has one, as
`.principles/audits/NEW_ID.json`, naming NEW_ID and keeping every audit and finding it holds. Then it
removes both under ID. The result's `status` is `renamed`, `principle_id` is NEW_ID, `wrote` lists the new
files and `removed` the old ones. Commit them together, so git sees the move. list-member-problems and
list-open-findings then report the principle as before, under NEW_ID.

Afterwards every command given ID, or any earlier id in `former_ids`, refuses it with `principle_renamed`,
naming NEW_ID, and create-principle will not take it again. Since a rename changes nothing the principle
says, show-principle does not report the map as changed since its last audit.

Not built yet: a decision on an open finding whose `raised_in` cites a commit from before the rename is
refused with `raised_in_not_found`, since the record is read there under NEW_ID only. Cite a commit from
after the rename, which holds the same record.

It does not change prose, tickets, commit messages or other history that names ID: they keep the old id.
Change any of them you want to name the new one.

NEW_ID is checked as create-principle checks an id: `invalid_id` when it is not lower-kebab-case,
`principle_exists` when it is mapped, and `map_removal_not_committed` while its map is still at committed
HEAD. An audit record already under NEW_ID is refused with `audit_record_exists`, so no record is
overwritten. An audit whose correction is not submitted yet is refused with `audit_open`: finish it, then
rename. A record a later copy of this tool wrote is refused with `newer_audit_record`, since rewriting it
would lose what this copy does not know. `sticking-to-your-principles` keeps its id, which setup and its
hooks name: renaming to or from it is refused with `meta_principle_id`.
