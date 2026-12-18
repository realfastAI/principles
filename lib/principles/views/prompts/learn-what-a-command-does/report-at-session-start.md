Run by a SessionStart hook, not by the agent: it prints what the agent should act on as a session starts, and the host
adds that to the agent's context. It reads the hook's JSON on stdin until stdin closes, or until a second passes with
nothing more, so a shell that leaves stdin open is not kept waiting; it reads nothing from a terminal. It always exits
0, since a host adds a SessionStart hook's output to the context only on 0, and shows the user an error on any other
status. In a project with no maps it prints nothing.

Otherwise each line it prints starts `principles:`. Input that is not JSON, or names no source a host sends, is read as
a startup. First, when one principle has a member an audit assessed that changed since, comes a line counting them,
saying its audit no longer covers them, and asking the agent to run, before the user's task, the `list-member-problems
ID` command that offers acknowledging them or auditing again; when several principles have, one line counting the
principles, with the `list-member-problems --short` command that lists them, so the line does not grow with their
count. An edit to a member no audit has assessed is not counted here, since it carries no verdict to act on. In git, a
line follows for each principle with members no baseline holds yet, as a session that ended mid-mapping leaves them,
saying which files to commit, or the audit to run when every file is committed already. Outside git only an audit gives
a baseline, so that line would repeat at every session, and is left out. Then, while any principle awaits its first
full audit, one line counting them, naming none, asks the agent to start one background subagent to follow
`show-first-audit-brief`, tell the user, and relay its result. At resume and compact, when one may be running already,
it gives the count alone and asks for no second one. Then, while a full audit has completed and nothing in the project
has every session check the principles, at startup and clear one line counting the audited principles asks the agent to
offer setting principles up in its first reply, with `show-meta-principle-passage` to run on a yes; at resume and
compact it gives the count alone, asking nothing. It records no decline, and repeats until setup. Then, while any
finding an audit deferred or accepted is open, the one line `list-open-findings --short` prints, worded for the
session's start, and short on resume, whose conversation holds the whole line already. Then, while
`turn-on-request-logging` has set request logging up here but the host running this session was launched without the
launch file, so none of this session's requests is logged, one line says so and gives the `claude --settings` line,
resuming this session, for the agent to ask the user to relaunch with; without it, audits read older sessions' requests
as if they were this one's. It tells from the command lines of the processes it runs under, as `ps` gives them, never
from a logged request, since a hook is not given the host's telemetry settings. It says nothing where `ps` cannot be
run or cannot see them, as in a sandbox, and nothing while the user's own settings log every session.

Last, where a later release of principles wrote maps or audit records here, one line counts those this copy is too old
for and says how to update it, ending with the line for the user to paste; none of their members is counted above. At
resume and compact it says only that the copy is still too old, and the command that says how to update. Under the Pi
extension each such record has a line of its own, and such a map is reported as a refusal. Where none is too new but
Claude Code's record of installed plugins holds a newer version of the running plugin, as an update while the session
ran leaves it, one line names both versions and asks you to have the user type `/reload-plugins`, which loads it and
keeps the conversation; it comes back at each start and compaction until they do.

It also keeps this project's request log to the size limit `turn-on-request-logging` set. Once the report is made, while
logging is on here and the log takes more than its limit, it deletes the oldest request and response files directly
under `.principles/request-logging/requests/`, by when each was last written, until 90%% of the limit is left, the
running session's old ones included. It keeps the newest request and whatever was written after it, the host's index,
links and any other file; leaves a file it cannot delete; stops after 2 seconds, leaving the rest to the next start; and
prints nothing of it, since `show-logged-requests` counts what is gone. It deletes nothing while no limit is set or its
file cannot be read, or while git does not ignore the folder.

When the maps or members cannot be read, as `list-member-problems` would refuse, it prints instead the refusal's code
and that command, whose refusal says why and how to repair it, and still exits 0. Stdin that cannot be read is read as
empty input. Any other failure prints one `principles:` line naming it, and exits 0 too.
