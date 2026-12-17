Use it when the user asks where to put guidance that both Pi and Claude Code should follow. Each host reads its
own root file, and Pi reads only the first usable of `AGENTS.override.md`, `AGENTS.md`, `AGENTS.MD`, `CLAUDE.md`
and `CLAUDE.MD`, so an answer from either host's documentation alone can name a file Pi never reads here. It writes
nothing, and refuses with `pi_project_needed` outside a project where Pi is in use: one with a root `.pi/` folder, or
a run by the Pi extension.

`root_entries.pi` gives the `status` of Pi's root file, `selected`, `absent` or `not_determined` with its `reason`,
its `path` and the files it `shadowed`, with `why` and the `basis` of the prediction: Pi 1.7.0 started at the
project root in a trusted project. `root_entries.claude_code` says whether the root `CLAUDE.md` `exists`.
`next_action` names the file to read and judge, or says that Pi or Claude Code reads no root file here yet.
