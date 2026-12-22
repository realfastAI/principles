Use it to see which costs keep recurring in this project's recent work, so you can pick one harness change that
would stop one, without waiting for your person to complain about it. It reads this project's Claude Code
transcripts from the last 7 days and prints only kinds of cost, counts, times, program names and session ids, never
text, arguments or paths from a transcript. It writes nothing.

A transcript holds your person's words and the session's whole work, so it refuses with `transcript_reading_off`
until your person has said yes. Ask them as `%{executable} turn-on-transcript-reading --help` says, then run that
command on a yes.

`window` says how many days it read, how many transcripts and tool calls they held, how many of those calls
subagents made, and whether it read them all. A session start waits on it, so it stops after 5 seconds, even inside
a transcript, and `window` says what was left unread: `the oldest` are transcripts, since it reads the last written
first; `the newest part of one transcript` is the latest work in the last it read, since it reads each from its
start, so a cost that seems to have stopped may have come back there.

`rows` lists each cost that came back at least twice in the window, the most frequent first. A row leads with its count,
split between the main session and subagents, which load different context, so you can put a fix where the cost happens.
Then come the time it last happened, in UTC, its shape, and the program each command ran first, up to three, the most
frequent first; a later part of the command may have made the cost. A command running more than one `principles` command
is named by each, joined by ` + `, since which gave a refusal cannot be told, and its exit counts as an error even where
one of them answers a question. `principles, other subcommand` is a run whose command, never printed, is none this
version has: mistyped, missing, another version's, or given through a shell function or a variable the call does not
set. A cost your last change removed stops coming back, and its count falls as it leaves the window.

The shapes:

- `tool error, CLASS`, its class told from the error's text by a fixed table, or `other` when none matches.
- `principles refused, code CODE`: each refusal or usage error from `principles` that a call's output shows, whatever
  else the call ran and however it ended, named by the `principles` commands it ran. A call showing two counts two. A
  refusal may be a command working as it should: judge whether it was rework.
- `retried an identical call after an error`.
- `stopped again by a principles hook on the same call`, made again without doing what the hook asked.
- `script written over principles output`: a `principles` command piped into ruby, python, jq or node, however
  short. It may be a command `principles` is missing.
- `waited over 120 s for a result`. The transcript does not show a permission prompt, so some of these may be your
  person deciding on a call.
- `the person refused a call or opened a message as a correction`, told from the words a message opens with, such
  as "no" or "wait". It counts openings, not what your person meant.

One call can count in two rows, as a failed script does. Left out, as working by design: a `principles` hook's first
stop and the same call made again after it, a call the host held back to deliver a message and the same call made
again as it asks, a refusal by the host, an exit that answers a question, such as `grep` finding nothing or
`list-member-problems` finding problems, and waits on a sleep or an `until` or `while` loop, Monitor, TaskOutput, a
subagent or your person's answer.

`question` asks you for the last step below, at most one harness change from the rows.

To list the calls behind a count, give `--calls SHAPE` with a row, its shape alone, such as
`--calls "script written over principles output"`, or a line `--refusals-per-audit --short` prints, each as printed, or
a `refusals` entry from `principles` on. Its `calls` lists each call counted under that `shape`, the oldest first: its
time in UTC, whether the main session or a subagent made it, its session id, and the program the row names it by, the
`principles` command a script read, or `the person's own, no command` for a correction. A shape that came only once is
listed too. What no call was counted under, such as one mistyped or part of one, is refused with `no_such_cost`, whose
repair lists at most five that hold it, kinds first, then lines of `--refusals-per-audit --short`, those met most first,
each with the command that lists its calls, over the same window. `--calls` is refused beside `--short` or
`--refusals-per-audit`.

To read a release's bet on refusals, give `--refusals-per-audit` in place of `--calls`. Its `refusals` lists each
refusal the rows count, and those met once, the oldest first, each as `--calls` names a call, then `code CODE`;
`refusal_count` says how many. `audits_completed` counts the audits completed in the window, by the time each record
says, each once, from every version git holds of each audit record the project still has; an acknowledgement or an audit
left open counts none. `refusals_per_audit` divides the two, or says `not known` and why: part or all of the window went
unread, so refusals there are not counted, or under 5 audits completed, too few to judge by. The rate is an estimate: a
refusal is counted while its status and code show in the call's output as printed, so one piped to `jq`, written to a
file, discarded, cut off or met inside a script is missed. It can be too high too: a call that runs `principles` and
also prints a saved refusal counts that one. One made with `--project` for another project is counted here. Not every
refusal is at an audit command, and one may be a command working as it should: judge which count.

A bet is read from a release's tag, not from now, so give `--since TIME` with `--refusals-per-audit`, or with `--calls`
for a line it printed, to start the window there. TIME is an ISO 8601 time with its zone, such as
`git log -1 --format=%%cI v0.1.11` prints; `window` then says `since` and the time in UTC. Your person agreed to the
last 7 days, so a TIME before that is refused with `longer_than_agreed`: to judge a bet over longer, run it within 7
days of the tag, then within 7 days of each run, from that run's time, and add up the counts. The window always ends
now: to read a span that ended earlier, subtract a run starting at its end. Both read for up to 60 seconds, not 5; when
`window` still says something was left unread, give a later `--since`. The rows take no `--since`.

Beside `--short` it prints lines: the rate, with what it was counted from, the 10 most frequent rows, each a count,
command and code, then how many more rows and refusals there are, if any, and the command that lists every refusal.

With `--short` alone it prints, for a session start, one line saying how many kinds of cost recurred and how often the
largest did, the command that lists them, and the question, with `(reading stopped early)` when the 5 seconds left
something unread; nothing until your person has said yes, or when none recurred in what it read.
