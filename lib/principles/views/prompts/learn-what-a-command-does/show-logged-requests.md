Use it after request logging was turned on and the host relaunched with the launch line, to see what was
captured: whether requests arrive, from which sessions, and how much of the disk they take. A long session writes
its whole context with every request, so the folder can grow fast. A logged request holds the user's account email as well
as the working context, and the host writes its files readable by other local users, behind a folder
`turn-on-request-logging` makes readable only by its owner.

It writes nothing. It refuses with `request_logging_unguarded` while `.principles/request-logging/` exists
without its `.gitignore`, and with `request_logging_not_ignored` while git does not ignore every file there, before
reading a logged request.

`folders` says under `read` which folder the sessions come from: `project_folder`, this project's
`.principles/request-logging/requests/`, where a launch with the launch file writes, or `user_folder`, the user-level
folder request logging in the user's own settings writes every project's requests to, which is read, kept to the
sessions this project's session-start hook registered, once it holds one of them. `unread_in_project_folder` counts
the `files` and `bytes` the project's own folder holds, and its `removed_requests`, while the user-level folder is
read; when it is not zero, a session launched with the launch file is not shown, so tell the user.

`size_limit` is about the project's own folder, whichever is read: its limit as `max_bytes`, null for none, what its
logged requests and responses take as `log_bytes`, and under `says` what that means and the command that sets a limit,
or that the limit's file cannot be read.

`sessions` lists each session the host's `requests/index.jsonl` names, by when its first request was sent, with its
`session_id`, its `requests`, every one its index lines name, removed ones included, `requests_kept`, those whose
request file is still there, the `files` its requests and their responses fill, their `bytes`, and
`first_request_at` and `last_request_at`, in ISO 8601 UTC from the index's timestamps; a session none of whose lines
gives a time has null for both and comes last, in the order the index first names it.
`orphan_requests` counts the request `files` no index line names, and their `bytes`; judge why from the session. An index line that is not a JSON object naming a session and its files is left out.

`removed_requests` counts the requests the index names whose files are gone, since the index keeps each one's line,
and `oldest` says, under `request_written_at`, when the oldest request kept was written, null when none is. Do not
read the time before it as nothing sent. A session's `requests` counts its removed ones too. A removed request that
got no successful response has no line, so no count holds it.

`--short` prints one line instead, to see that the log is alive with no script: whether this session is logged, as
the launch file and the host's command line show it, or that logging is off here, or that this cannot be read, as
where a command sandbox hides other processes, with how long ago the newest request kept was written, which shows the
log is alive but not that this session writes to it, so run it outside a sandbox to tell; when
the requests kept were written, oldest and newest; how many are gone, or that they cannot be counted, as the index
names none, or, with neither a request nor the index kept, that no request is logged; and how much the project's
own log holds, beside its limit, or that its limit's file cannot be read, so no request is deleted for size until it
can.

The JSON never says whether the session you run in is capturing: the host's telemetry variables never reach your
shell, so judge that from the sessions and their sizes, or from `--short`.

`newest` names, under `request_written_at`, when the newest request file was written, in UTC, and under
`session_id`, the session of the index's newest line; each is null before there is one. Compare the time with now to
judge whether requests still arrive.
