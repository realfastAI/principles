Use it when you are done capturing the requests the host sends, so later sessions stop filling
`.principles/request-logging/requests/` with copies of their whole context.

It empties the `env` of `.principles/request-logging/settings.json`, the launch file, and lists it under
`wrote`, so a host started with that file captures nothing. Where request logging was never turned on it writes nothing.
It deletes no logged request: those already captured stay in the folder, which git ignores. A host already running keeps
capturing until it is relaunched, which `next_action` says.

It also takes off the size limit of this project's log, removing `.principles/request-logging/size-cap.json`, which it
lists under `removed`, so no request is removed while none replaces it.

Before writing, it refuses with `request_logging_unguarded` while the folder exists without its `.gitignore`, and
with `request_logging_not_ignored` while git does not ignore every file there.

With `--for-user`, it undoes request logging turned on in the user's own Claude Code settings, which every session
they start reads, from the Desktop app and IDEs too. It writes nothing there, since the file is the user's: it prints
the file as `settings_file`, the entry that is request logging's alone under `remove_from_env`, and under
`remove_if_added_for_this` the telemetry entries the user may also have set for telemetry of their own, which only they
can say. It deletes no request of this project's, but prunes the user-level folder's sessions that no project
registered, as `remove-logged-requests` does, giving only their counts under `pruned`. Every host started since the
entries were added keeps capturing until it is relaunched.
