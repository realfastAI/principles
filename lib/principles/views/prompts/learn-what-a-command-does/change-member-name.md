Renames MEMBER of principle ID to NAME, the short name that states its intent and leads it in output. Use it to name a
member mapped before members had names, or one whose name no longer says what it makes the agent do. MEMBER is the id
`show-principle` lists, never a name: a name is for reading, so renaming a member breaks no printed command, and its
key stays. The next full audit judges it again, as after a role change. The result prints under `member` its id and
new name. A name makes the map format 5: older versions refuse it, and
`format_raised` says so when this change raised it.

Run during a full audit, between an accepted assessment and its correction, to fix a finding in the map: list MEMBER
in the `changed_map_entries` of the fixed disposition it fixes, and submit the correction.

An id no member has is refused with `unknown_member`, a name included; a near miss is named under `did_you_mean`, as
for `change-member-role`.
