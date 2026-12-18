A member can be mapped and audited yet never reach the agent, or reach it in every request at a cost nobody
chose. This command is for seeing what actually reached the context: it reads the logged requests and
reports which mapped members' text each one holds. It writes nothing.

A captured request holds the session's whole working context and the user's account email, and the host writes its
file readable by other local users, so the command reads none while git might commit one. It refuses with
`request_logging_unguarded` while the folder's `.gitignore` is gone, and with `request_logging_not_ignored` while git
does not ignore every path there.

It runs `jq` and `rg` over the captured requests, with no slower fallback. While either is not on PATH it
refuses with `fast_tools_missing`, naming the missing tool and what it does here; ask the user before
installing it, then run the command again.

It opens with `members_by_status`, how many members have each status, every status named. Then it prints
`members`, one entry per mapped member: its `principle`, its `member` key, then, for a member moved since it was
mapped, its `id`, where it is now, since its key names where it was, then its `status`, the `seen_in` requests that
held its lines, `channels`, how many of them held it by each `channel` below, its `most_bytes` in one, and the
`segments` it was seen in. That stays within a tool result however
many requests are logged. `--places` prints instead, under `seen`, each place its lines were found, which grows with
every request, and `--member KEY`, given once a member by its key or by the id `show-principle` prints, the same for
those members alone, refusing a name no map holds as `unknown_member`, with any key or id it is spelled like as
`did_you_mean`, each member's places in the order their
requests were sent, those with no time last: the `request` file, `request_at`, when it was sent, in ISO 8601 UTC from
the host's index, or null where its index line gives no time; for a request no index line names, `request_at` is
when its file was written instead, a little after it was sent, and `request_at_from` says `file_written`; the `query_source` the host's index gives it, its `request_kind`, for a `model_turn` its `turn_position`, the
JSON `path` inside the request, the `segment` (`reminder` inside a system reminder, `plain` elsewhere), the `channel` it came by, which tells the host loading a member from the agent reading or quoting it: `system`, the system prompt, `system_message`, a message whose role is system, which the host adds, as its skill and agent listings, `tool_definition`, a tool the request lists, `reminder`, a system reminder the host added to a message or a tool result, `tool_input`, what the agent sent a tool, `tool_result`, what a tool gave back, a command's printed output among them, and `message_text`, other text in any other message, whoever wrote it, or `other` anywhere else; the
`share` of the member's lines found there, the `count` of their occurrences there, the `offsets` at which each
starts, in bytes into the string at `path`, and their `bytes`, every occurrence counted, since a line sent twice
costs its bytes twice. A member is measured by its lines of 24 bytes or more, with leading indentation stripped, leaving out any line a member in another mapped file holds too, such as a header every source file opens with, which cannot say which file reached a request; a whole subagent file also by its description's value, which the host's agent listing sends. A line holding a Ruby interpolation, `#{...}`, or a named format placeholder, as this tool's own prompts hold, filled in as it prints, is found where a request line holds its fixed text in order, anything in each one's place, and is measured only while its longest fixed part is 24 bytes or more.
While requests are logged here, `list-member-problems` names each member with no such line under
`too_short_to_scan`, an `unmeasurable` one here, with the `move-member` that widens it. `orphans` counts the
captured requests the host's index gives no `query_source`, since it writes an index line only once the response
succeeds. `requests_by_kind` counts the requests read through as `model_turn`, a turn of the agent's own, `side_call`, a
call the host made on its behalf, such as a summary, under the same `query_source`, and `unclassified`, neither;
`kind_heuristic` says how each was told, since the host does not say: a request continuing a thread is a model
turn, any other under a listed side-call source is a side call, a list observed on one log, and any other request
is told by its shape; weigh a member missing from side calls as no gap. `model_turns_by_position` counts the model turns, each place's `turn_position`, as `turn_opening`, a request
that opens one of the agent's turns, `mid_turn`, one sent after a tool result, and `unclassified`, neither;
`model_turns_by_query_source` counts them by each `query_source` the host's index gives, a request it gives none
under `orphan`. `position_heuristic` says how each was told. `what_a_continuation_holds` says that a request
continuing a thread holds only what it added, so a member's places and channels there count that text alone.
`quoting_requests` names the
requests that name a captured request file, where the agent read or named one, so what was seen there may
be a quote of an earlier request rather than what the host loaded. `unreadable` names each request the scan could
not read, by its `request` file and its `reason`: `not_whole_json` for one that is not whole JSON, such as one a
host left truncated, and `not_decoded` for whole JSON the scan stops at, such as a list rather than a request,
or a request the scan did not decode to its end, such as one the host rewrote while it read.
Such a request is not scanned at all, rather than in part, so a member it held is not counted.
`completeness` says how much the scan read: the requests `captured`, those under `unreadable` too, the `leaves`,
strings, in those it decoded, and `complete`, true only when it read every request through. A full audit's
`requests` and every `seen_in` count only the requests read through, the captured ones less the unreadable. Read an
`absent` as proven only while `complete` is true, and only of the requests kept: `requests_gone`, a line after the
counts in `--short`, says how many were removed from the log, while any was.
Nothing from a request's text is printed, and `wrote` is empty.

`--short` prints lines instead of JSON, and no `status_meanings`, to read before or in place of the whole result: first the counts by status,
then the requests captured, whether the scan was complete, how many requests were unreadable and how many quote a logged
request, then the requests by kind and the model turns by position, in all and by query_source as `source opening/mid/unclassified`; then what a continuation holds; then what each member line says; then one tab-separated line a member, with its status, principle, member key, followed by `(now ID)` once
moved, the segments it was seen in, and its requests by channel as `channel:count`, each
or `-` for none.

`status_meanings` says once what each `status` means, `not_a_carrier` first. A full audit's `logged_requests` part
prints it too, with `model_turns_by_position`, `model_turns_by_query_source`, `position_heuristic` and
`what_a_continuation_holds`, and `text_newer_than_every_captured_request` names each member whose text changed after
`newest_request_at`, so what the requests show of it is its earlier text.
`text_changed_while_a_captured_session_ran` names each member whose text changed while a logged session ran, when no
logged session began after the change: whether that session reloaded the text as it resumed is for you to weigh.
