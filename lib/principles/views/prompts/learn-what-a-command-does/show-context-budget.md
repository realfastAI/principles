Use it to see how much of each turn's context the host loads before the work starts. Every turn opens with a
request that carries the whole context again: the system prompt, the tool definitions and every message so far. This
command reads the logged requests and measures each turn opening. It writes nothing.

A captured request holds the session's whole working context and the user's account email, so the command prints
counts and ids alone, never text from a request. It refuses with `request_logging_unguarded` while the folder's
`.gitignore` is gone, and with `request_logging_not_ignored` while git does not ignore every path there. It runs
`jq` to find the turn openings, and refuses with `fast_tools_missing` while `jq` is not on PATH. It reads every
logged request to find them, so it takes longer as the log grows.

`sessions` lists each session by `session_id`, in the order its first turn opening was sent, a turn opening being
a request that opened one of the agent's turns; a request that is not whole JSON is left out, as it cannot be read.
Each session gives its `trend`, its `last_turn_opening`, with the `members` it sent, and
`members_across_turn_openings`, so the bare command is bounded by the sessions logged, not by their turns. A turn
opening gives:
- `request`, the logged request file;
- `request_at`, when it was sent, in ISO 8601 UTC from the host's index;
- `bytes`, its system prompt, tool definitions and messages, each written as compact JSON, its other keys left out;
- `dropped_bytes`, the bytes left out of `bytes` for the thinking blocks its response says the server dropped, which
  cost no tokens;
- `input_tokens`, the host's own count from its response: input, cache-read and cache-creation tokens together. It is
  null, never 0, where the folder holds no response file the index names for it, or that response gives no `usage`.
- `bytes_per_token`, its `bytes` for each of those tokens, to two places, or null without them;
- `parts`, its bytes split by what they hold, each `part` with its `bytes`, summing to the request's: the
  `system_prompt`, the `tool_definitions`, the `deferred_tool_definitions`, those of the tools the host defers
  loading, sent whole though the model sees one only once a tool search loads it, the `reminders` the host added to
  messages and tool results, tags included, the `system_notices`, messages whose role is system, and the
  `conversation`, the rest of every message so far, what the agent sent a tool included. Each system notice's `kind`
  is `resent` where the same text was sent earlier in the request, and `first_sent` otherwise; it is told by comparing
  texts, never by reading them. Each part's `estimated_tokens` is an estimate, not the host's count: the host counts
  tokens for the whole request only. It is the part's share of `input_tokens` by bytes, at that request's own
  `bytes_per_token`, rounded so the parts' estimates sum to `input_tokens` exactly, and null where `input_tokens` is.
  Thinking text and JSON tool schemas can take more bytes a token than prose, so read a part's estimate as roughly
  right, not exact. The host does not say whether it counts deferred tools' definitions as input; a fit of input
  tokens against bytes across one log's turn openings gave about 0.25 tokens a deferred byte against 0.31 for the
  rest, so they appear to be counted, and take their share.
- `members`, the bytes of mapped members' text it sent, by `principle` and by the `part` they were
  sent in, the principle's ids and counts alone: `members`, how many of its mapped members were seen there, each once
  however often it was sent, and `bytes`, every occurrence's bytes, since each was sent and costs its share. Those
  bytes are inside that part's `bytes`, not added to them, and count the text's own bytes, where a part counts it as
  JSON writes it, so a quote or a line break in it costs its part a byte more than it adds here. They are found as
  `show-members-in-logged-requests` finds them, by each member's lines long enough to tell apart, so a member with
  none is not counted, and a line two members share counts for each.

A session's `members_across_turn_openings` are the same, summed over all its turn openings. A member is resent at
every turn opening, so this sum grows with the session's turns; the last turn opening's `members` are the load in
context now, beside its parts.

Each session's `trend` runs from its first turn opening to its last: `from` and `to`, when each was sent;
`turn_openings`, how many there were; and its `bytes` and `input_tokens`, each with its `first`, its `last` and its
`change`, null where either end is null.

A turn opening no index line names, as when the host logged a request but not its index line, has no session,
send time or response. Such turn openings come last, together, with a `session_id` of null and no order among
them, so their `trend` has null times and tokens. `--short` labels their line `no session` and gives one of them by
part. `--session` cannot name them.

`--session ID` shows that session alone, with `turn_openings`, each of its turn openings in the order sent. It refuses
with `unknown_session` where no turn opening was sent in it, listing the `sessions` there are, since an empty list
would read as a session with no turns.

`--short` prints the same facts as the bare command, a line a session, for reading at a glance: a line saying what
each line holds, then one line a session, in the same order: its trend, then its last turn opening's bytes by part, a
part's kinds together, and its last turn opening's `members`' bytes by principle, the largest three and how many more.
A null shows as null. With `--session`, it prints that session's line alone.

A request that continues a thread, or follows a tool result, sends only what it adds, so it is not measured here.

`requests_gone`, a line after the first in `--short`, says how many requests were removed from the log, while any was:
no turn one of them opened is in any count here.

It lists no file under `wrote`, as a read.
