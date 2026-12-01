Run by a PreToolUse hook on Edit, Write and Bash, not by the agent: an agent edits a skill, a rule or an instruction
file by habit, without reading that kind's practices, so the first such edit in a session is stopped once and pointed
at the page. A hook's added context reaches the agent only after the tool has run, but a denial's reason reaches it
before it retries, so this denies rather than adds. It reads the hook's JSON on stdin and always exits 0.

A Bash call counts as an edit of each file its command names as one it writes: a redirect's target (`>` or `>>`),
the files `tee` is given, the destination `cp` or `mv` names, and the files `sed -i` or `ruby -i` edits in place,
each placed by the call's `cwd`. A file a script works out for itself, a directory destination, and a command behind
a prefix such as `sudo` are not seen. A command that only reads a carrier, such as `cat` or `grep`, is not stopped.

When the file is in the project and of a carrier kind a host loads by itself, `instructions`, `rule`, `skill`,
`subagent` or `hook_configuration`, and this session has not been pointed at that kind yet, it prints the hook's JSON
with `hookSpecificOutput.permissionDecision` `deny` and a `permissionDecisionReason` naming `show-carrier-practices
KIND` and asking for the same edit again. It leaves an empty marker for that session and kind under
`principles-carrier-pages` in the temporary folder, outside the project, so the retry and every later edit of that
kind go through, by any of the three tools, and a new session asks again. Any other call, input it cannot read, and a
folder it cannot write print nothing, and the edit goes through. A script a hook runs is not recognised here, since
the path alone does not show it.
