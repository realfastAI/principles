Use it before you capture the requests the host sends, to see which mapped members' text reaches the agent's
context. The project's first full audit to complete names it in `submit-answer`'s `next_action`, for the agent
to offer the user, while no request is logged here. A request holds the session's whole working context, the files
read and every tool result, so it must never be committed: this command sets up a folder git ignores before anything
is written there.

It writes `.principles/request-logging/.gitignore`, holding `*`, unless it is there, so git ignores the folder and
all it holds, and lists it under `wrote`. Then it asks git whether it ignores the folder's files and every file
already in it. Outside git, or when git tracks a file there, it refuses with `request_logging_not_ignored` and
removes what it wrote; its repair says how to make git ignore the folder.

Once git confirms it, it writes `.principles/request-logging/settings.json`, the launch file, and lists it under
`wrote`, unless it holds that already, when `next_action` asks for a relaunch only if the host was not started
with the launch line, which `show-logged-requests --short` tells. Its `env` turns Claude Code's
telemetry on with its metrics, logs and traces exporters set to `none`, and asks the host to write each request's body
under the folder's `requests/`, by its absolute path. Claude Code documents reading these variables at launch, from a
file passed with `claude --settings`, and ignoring them in a project's own settings. A real launch wrote the bodies with
the exporters off, read from `--settings` as from variables exported in the shell. A logged request holds the user's
account email as well as the working context. The host writes each file readable by other local users; this command
makes the folder, when it is new, readable only by its owner.

It prints `launch_line`, `claude --settings` and the launch file's path, for the user to start Claude Code with.
Capture starts only on that launch, so the host must be relaunched with it. It is a line, never an alias, since an
alias would capture in every project the user starts the host in; each checkout or worktree writes its own launch
file. `resume_line` is the same line with `--resume`, to keep the conversation. The line starts the host from a
shell; a host the Desktop app or an IDE starts is not given the file. `next_action` says what a logged request
holds, that the launch file overrides a telemetry exporter the user set up, for that launch, and that
`turn-off-request-logging` deletes no logged request. Git ignores the folder, but a backup or an archive of the
project still holds it.

It keeps the size limit of this project's log in `.principles/request-logging/size-cap.json`. `--max-gb N` sets it in
GB, a number above 0 such as 2 or 0.5, and `--max-gb none` takes it off; any other value is refused with
`invalid_max_gb`, before anything is written. With no number it keeps the limit there is, and sets 2 GB only where the
log holds no request yet: a log that already holds requests gets no limit until you give one. Once the log takes more
than its limit, each session start deletes its oldest requests, as `report-at-session-start` says: only then, so a
long session can pass it until the next start. A session in a linked worktree keeps that worktree's log, not the main
checkout's. `size_limit` gives the
limit as `max_bytes`, null for none, what the logged requests and responses take as `log_bytes`, and under `says` what
to tell the user. The user-level folder has no limit, so `--max-gb` is refused beside `--for-user`.

`explain_to_user` is a paragraph for the agent to give the user before the relaunch: what a logged request holds and
who can read it, that subagents' and side calls' requests are logged too, its disk use, `remove-logged-requests` and
`turn-off-request-logging`, and that `--resume` keeps the conversation while any relaunch stops background agents.

With `--for-user`, it turns request logging on for every session the user starts, from the Desktop app and IDEs too,
which a launch line cannot reach. It writes nothing in the project. It makes the user-level folder outside every
repository, readable only by the user, and lists it under `wrote` when it is new. It prints the user's Claude Code
settings file as `settings_file` and the `env` entries to add to it as `add_to_env`, and never writes that file.
`add_to_env` leaves out each telemetry exporter the settings already set, reading only the names of their `env`
entries; it holds every exporter when the file cannot be read, and an exporter set in the shell or a project's
settings is not read, so `next_action` has you ask the user. Give
the user `explain_to_user` and get their agreement before they add the entries: every session in every project is then
logged, and only the sessions of mapped projects, each registered by the session-start hook once the folder exists,
are kept. Like every request-logging command, it prunes the folder's sessions no project registered, giving only their
counts under `pruned`. `turn-off-request-logging --for-user` names what to remove.
