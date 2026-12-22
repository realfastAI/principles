Adds PATH to principle ID, with ROLE saying the part it plays, such as "states the principle" or "fails the build". Add
one member per command. The result names the member it added under `added`, and how many the map now holds as
`member_count`; `show-principle ID` lists them all. ID must be mapped already, except `sticking-to-your-principles`:
while it has no map, its first add-member creates the map, with the description and activation
`show-meta-principle-passage` shows, and that member, naming what it wrote under `map_created`, which no later
add-member has. Its question says to commit the map, how to show it, what to do next and, while a correction may be
open, how a fix claims the member, only with a principle's first member or, in git once it has a commit, while the map
file is as last committed, so members mapped in one sitting do not each repeat them. While one or two members are mapped
and no full audit is known to have completed, it asks whether every carrier is included and whether a member belongs to
another principle: a question, not a minimum size or a merge. `--plugin NAME@MARKETPLACE` maps PATH inside an installed
plugin, whole and read-only, refusing a location flag (`plugin_member_located`); audits compare its pinned hash.

The location flags narrow the member; omit them for a whole file. Give both to take a passage within a section:

- `--section HEADING`: a Markdown heading's exact text without its # marks. The section runs to the next heading of the
  same or a higher level.
- `--starting-at TEXT`: one literal opening; without `--ending-at TEXT`, the passage ends at its line's end. In
  Markdown, `added.continues_to_line` is the last line of a paragraph or list item that runs on past it. A new literal
  ending must occur once after the complete opening in the selected region; overlapping matches count.
  `ambiguous_passage_end` refuses before writing, with exact `eligible_ending_count`, up to five `ending_candidates`
  (1-based line/character column), and `ending_candidates_omitted`: quote more specific closing text. Existing stored
  members and evidence use the first ending with unchanged hashes; only new add/move is stricter. The member's id ends
  with `@TEXT`, which `change-member-role` and `start-audit --member` take. This tool quotes it in each command it
  prints. For manual typing, choose short TEXT without backticks, quotes or `$`.
- `--query '$.FIELD'`: one top-level field of a Markdown file's frontmatter, such as `$.description`, which is what
  makes a skill or subagent load. A query is standard JSONPath, so a name with a hyphen goes in brackets:
  `$['allowed-tools']`. The member is the field's `key:` line and the indented or list lines after it, as the file
  writes them, so respelling the key or editing its value is a change. It takes no other location flag.

A new member needs `--name NAME`, its intent shown first in output, never a lookup key, and `--reason REASON`, why its
carrier puts the principle in context only when its work is in hand, ending in what would show it false by host channel
or `seen_only_as_read`; else `unjustified_member`. They make the map format 5: if that raises a map holding members,
`format_raise_not_agreed` refuses, with `upgrade_steps`, unless `--raise-format`, after which `format_raised` names it;
without it, a member given neither joins at the map's format, which `list-principles` counts `without_a_name`. A write
that leaves the format where it was names it in `format_kept`.

`--check COMMAND` names the command that enforces this member, such as a build task that fails on a broken rule. Each
audit asks you to run it and report its exit status. A check passes when it exits 0 and fails on any other exit status.
It is reviewed first once added or changed. This tool stores the command and never runs it; `change-member-check`
changes it.

If the keeping principle's map was removed, commit that removal before its first add-member recreates it:
`map_removal_not_committed` refuses while its map is at committed HEAD, `git_history_unavailable` when unverifiable.

`added.in_context` says in plain words when Claude Code loads the file (never, naming what runs it, for a script or hook
file), with its `bytes_each_time` (imports uncounted), the member's own `member_bytes` and a skill's or subagent's
`description_when`; if it loads every session or with files read, it asks if a page would serve.
`added.new_loading_scope` appears when this member has known literal loading-scope qualifiers not already mapped and at
least one prior known scope differs: `scope` and `already_mapped` (grouped `member_ids`) give the new and prior facts,
and the question asks, once per new scope, whether carriers will be available where the principle applies or should link
to another carrier. Its `loading_basis` (`host: claude_code`, `kind: documented_prediction`, `session_start_assumption:
project_root`) is not observed delivery or a Codex derivation. A scope holds when, context, invoked_by, skill_part,
description, files and paths_field as written, not sizes, hook references or reading globs. `not_loaded` is a known
no-load prediction; `not_determined` and `no_known_carrier`, even nested, are unclassified: `not_compared` lists each
such `member_id` and `scope` only beside a positive hint, never as evidence. Unknown new scopes, or only unknown prior
ones, give no new-scope field or cue. `added.consecutive_sections_elsewhere` names other maps' members in consecutive
complete Markdown sections of the same underlying file (heading locators alone, meeting without overlap or gap), with
path, role and current lines, only while every named map lacks a completed full audit, and asks whether they carry one
rule or distinct principles; location alone does not decide. Unreadable or unknown audit or member facts are left out.
`added.whole_file_elsewhere` lists other principles holding the new whole-file member's file whole, by path or link.
`added.member_sets_overlap` gives each other map sharing, by member id, the new member and one more, `shared`, and at
least two thirds of `members_in_either`. Either asks whether each should hold only the passages that carry it
(move-member) or they are one principle: add one map's members to the other, then remove-principle.

When the new member shares a line with members already mapped, `added` names them, since one edit there shows as a
change to each: `overlaps` lists those in this principle, and `mapped_elsewhere` those in other principles, each with
its principle, its id, its role there and its `first_line` and `last_line`, a linked file's under the path it was mapped
by. Check that your role fits beside theirs. The member is added and the exit is 0, but where it and one in
`mapped_elsewhere` are both passages, `status` is `added_decide_if_same_principle`, not `question`, and
`already_mapped_by` gives each such principle its passages: if this one should not hold it too, `remove-member` it; else
say in each description how they differ, or join two that as wholes say one thing. A whole file, new or mapped before,
shares lines with every passage in it, so it is only in `mapped_elsewhere`. A member spanning exactly the new member's
lines is marked: in this principle by `same_lines_as`, in another by `"same_lines": true`. Equal lines may still differ
within a line, so for `same_lines_as` keep one if they are one member mapped twice, or say in the role why two share
them. A `mapped_elsewhere` entry holding all the new member's lines gives `"spans_these_lines": true`, and one within
them `"within_these_lines": true`. An edit to the held text edits the holder; one outside the shared lines reaches only
the holder. The question says when to check the text on a first or last line two share. Empty fields are left out.
