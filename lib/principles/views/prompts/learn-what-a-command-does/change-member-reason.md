Replaces the reason of MEMBER of principle ID with REASON: why its carrier and place put the principle in context when
its work is in hand and keep it out otherwise, ending in the observation that would show it false, by host channel or
`seen_only_as_read`. Use it when an audit finds the reason false or missing, or the member moved to another carrier.
MEMBER is the id `show-principle` lists. The result prints under `member` its id and new reason. A reason makes the
map format 5: older versions refuse it, and `format_raised` says so when this change raised it. The next full audit
judges the member again, as after a role change.

Run during a full audit, between an accepted assessment and its correction, to fix a finding in the map: list MEMBER
in the `changed_map_entries` of the fixed disposition it fixes, and submit the correction.

An id no member has is refused with `unknown_member`; a near miss is named under `did_you_mean`, as for
`change-member-role`.
