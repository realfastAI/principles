Lists every mapped principle, with its members counted by whether they changed since the last audit.
Run it to decide which principle to look at or audit.
To say what principles are in place and what each still waits on, give `--open-findings`, rather than joining
this list with `list-open-findings`: each row adds `open_findings`, one line per finding its last completed audit
deferred or accepted, with its id, whom it waits on, or that it is accepted, and how many days it has been open.
To loop over the principles in a shell, give `--lines` rather than pulling ids out of this JSON: it prints each
mapped principle's id alone, one per line, a map it cannot read included, and nothing when none is mapped.
With nothing mapped, `next_action` names `list-candidate-files`, which surveys the project's principles for the user.
When some of a principle's members have no name or no stated reason, as in a map written before members had them,
its row adds `without_a_name` and `without_a_reason`, each only when not zero. `name_the_first` is the
`change-member-name` for its first member without a name, in map order; give it the name and run it. Where naming
would raise a map older copies read, it first states the raise and the release that reads it, and adds `--raise-format`.
When the `sticking-to-your-principles` map has no members, its row adds `no_members`: setup no longer writes
that map before its first member, so an earlier setup, or removing its last member, left it. It names the map's
file to remove, and the command whose printed add-member adds its first member.
When a later release of principles wrote a principle's map, its row has `state` `newer_map` in place of its members.
When it wrote the audit record, the row adds `record_waiting_on_an_upgrade`, the record's `format` and
`format_first_release`. Leave both files as they are. `next_action` says once how to update, and offers
`show-principle` and `start-audit` only while this copy can run each on one of the principles.
