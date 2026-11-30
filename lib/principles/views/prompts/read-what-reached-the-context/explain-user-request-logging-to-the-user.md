Turned on in your own Claude Code settings, request logging keeps a copy of every request Claude Code sends to the
model, from every session in every project you start, from the terminal, the Desktop app and IDEs alike, until you
take the entries out and relaunch. Each holds your account email and the session's whole working context: the
conversation, the files read and every tool result, subagents' and side calls' too. They go to one folder outside
every repository, readable only by you. Only the sessions of projects mapped with `principles` are kept, each
registered as it starts: the rest, every session of any other project, are pruned at the next session start in any
project, or the next request-logging command, which give only how many. Each request is a whole copy of the context,
so the folder grows by megabytes a session until each project's `remove-logged-requests` trims it. The entries set
every telemetry exporter to none, overriding one you set up. Agree before you add them; capture starts in each host
you start or relaunch after the edit. To stop, run `turn-off-request-logging --for-user` and remove what it names.
