Gives your answer, filled from its template, to the request its `request_id` names; a REQUEST_ID you give must match.
Pass a JSON FILE kept out of git with `--file FILE`; `--file -` reads stdin. This tool writes audit records at
`.principles/audits/ID.json`, never member guidance. In a full audit, make each fix after the assessment is accepted and
before you submit the correction that reports it; earlier fixes cause `stale_request` before an assessment's shape
check. An audit completed or acknowledged after an assessment/correction request causes `audit_completed_since_request`:
run `list-open-findings ID`, then start again. Keep `basis` unchanged; `last_completed_revision` identifies its
preceding record. Unsure a submit landed? If so, `show-audit ID` says `completed`, `audited_at` since you sent it; an
identical retry writes nothing or is refused. `set_up_offer`: ask the user `ask_the_user`; on a yes, run `on_yes`.

An observed assessment may give `observed_at`, the sighting's time to the second in `audited_at`'s form or with an
offset such as `+05:30`, kept as that instant in UTC; absent or null uses this audit's time. When the sighting is a
dated record you read during this audit, `observed_at` is the record's date, not when you read it. Wrong format, dates
after the answer or any date on not_observed, even null, cause `invalid_answer`. An observation judged afresh that
copies the last audit word-for-word causes `observation_repeats_last_audit` unless `observed_at` matches that sighting
or is null. Keep its date for a retained sighting; reword a later one, using null for this audit. Reworded text is not
judged. A location refusal (such as `ambiguous_passage`) or `invalid_check_result` names whose evidence, `recorded_at`
or check failed, and gives `fields`, each a `problem` and JSON `pointer` into your answer. `invalid_answer` names a
field ending in another template's placeholder: use this template or reword it. Set correction `action` to fixed,
deferred, accepted or disagreed; only a deferral may give `waits_on` text, one line naming whom it waits on to decide
what, which `list-open-findings` prints; null is allowed on any action. Never send when it was asked. A partial fix may
give `unfixed_part`: the rest, raised as a new finding. Else `invalid_disposition` names the finding. A legacy prior
finding's `still_holds` may claim an earlier `first_raised_at` with `raised_in`, a commit's full sha, as its request
explains. Refusals explain repairs: `raised_in_not_found` (also outside git), `raised_in_unreadable`,
`raised_in_lacks_finding`, `raised_in_time_differs`, `first_raised_not_earlier` (date must precede stored time).

Completed full audits list own/kept IDs in `deferred_findings` and `accepted_findings`, fixed/resolved IDs in
`resolved_findings`, each closed prior finding's decision/reason in `prior_findings_closed`, and none
disagreed/withdrawn. In git, `commits_since_base` lists commits touching each member's file, empty for uncommitted
fixes; `commit_with` commits only `files_to_commit`, stopping during an unfinished merge; replace its `-m` default as
`commit_message_to_replace` says. `cited_files_missing` lists missing cited files, not in `files_to_commit`; record
references remain. `head_moved_past_base` gives `base_commit` and `head` when HEAD moved without touching a member. If
its fixes changed a file another principle also maps, `other_principles_with_changed_members` names each such principle
and its members in fixed findings' files, by `id` with the `state` `list-member-problems` gives: `changed` when its text
now differs from its baseline, or `locator_lost` or `unavailable` when the fix broke where this tool finds it, which
`show-principle ID`'s `repair_with` repairs. Then re-audit that principle, or acknowledge a member's edit with
`start-audit ID --member MEMBER`. A changed file no fixed finding names is not checked. A correction's `next_action`
names `show-open-correction ID`, printing its answer, not in this result, to save, edit by hand and submit;
`correction_recovery` says what to retain. `format_raised`, or at an assessment `completion_raises_format`, never at a
first audit: releases before the one it names refuse to rewrite or start an audit on the record. One that locks out
0.1.2 to 0.1.6 needs `--raise-format`, refused with `upgrade_steps` to relay; `check_to_add_raises_format`, beside a
correction, says whom to ask before you give one. `--keep-format` drops resolved findings' history, so later audits do
not show their fixes, and, in a correction, a `check_to_add` its assessment gave; `format_kept` names the oldest release
reading it, each finding whose history or check it dropped, to say first in your report, and how to add it back, or that
it cannot be. A record is written at the lowest format it needs, so one can fall: `format_fell` says why beside a
completed one; a fall from an open one is as harmless.

In git, this tool reads the map at the audit base: fixed dispositions declare roles/checks in `changed_map_entries`,
text/additions in `changed_members`, removals in `removed_members`, leaving source files intact.
`invalid_removed_members` rejects invalid removal claims, `empty_correction_map` a map left without a
survivor/replacement, `claimed_change_missing` unchanged claims and `plugin_member_read_only` plugin members;
`members_added_awaiting_assessment` lack baselines. Role/removal claims require git (`map_entries_need_git`). The
correction question and `show-answer-check --help` cover the full rules and
`carried_assessment_cites_decided_finding`. For a `start-audit --member` request, `quote_not_found` refuses an
`old_line` or `new_line` not a line only its side holds, or "" where `first_changed_lines` is not, and one left out
reads as printed; else it prints `acknowledged`.
