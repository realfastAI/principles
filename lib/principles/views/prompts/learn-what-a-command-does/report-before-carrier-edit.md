Run by a PreToolUse hook on Edit, Write and Bash, not by the agent: an agent edits a skill, a rule or an instruction
file by habit, without that kind's check in view, so its first such edit is stopped once a context, a session's main
thread or each subagent apart, and asked again after a compaction or `/clear` empties that context. A hook's added
context reaches the agent only after the tool has run, but a denial's reason reaches it before it retries, so this
denies rather than adds. It reads the hook's JSON on stdin and always exits 0.

A Bash call counts as an edit of each file its command names as one it writes: a redirect's target (`>` or `>>`), the
files `tee` is given, the destination `cp` or `mv` names, and the files `sed -i`, `ruby -i` or `perl -i` edits in place.
A command is caught by its path, as `/usr/bin/sed`, by `gsed`, and after a variable it is given, as `LC_ALL=C`; each
relative path is placed by the call's `cwd` and any `cd DIR &&` before it. A cd inside brackets, `( cd DIR && … )`,
places only the paths inside them. Not followed: the files a script writes for itself, a cd to a folder a variable
names, a directory destination, and a command behind a prefix such as `sudo`. A command that only reads a carrier, such
as `cat` or `grep`, is not stopped.

When the file is in the project and of a carrier kind a host loads by itself, `instructions`, `rule`, `skill`,
`subagent` or `hook_configuration`, and this context has not been asked about that kind yet, it prints the hook's JSON
with `hookSpecificOutput.permissionDecision` `deny` and a `permissionDecisionReason` that carries the kind's check
inline, gives Claude Code's guidance for the kind as a plain URL to search for the setting or field changed, since it
is long, names `show-carrier-practices KIND` for where the host cannot be reached or says nothing, and says the same
edit retried goes through. It leaves an empty marker for that context and kind under `principles-carrier-pages` in
the temporary folder, outside the project, so the retry and every later edit of that kind go through, by any of the
three tools. Any other call, input it cannot read, and a folder it cannot write print nothing, and the edit goes
through. A script a hook runs is not recognised here, since the path alone does not show it.
