`total` is the bytes, not tokens, that Claude Code loads into every session here before any work, as this tool derives
from each carrier's path: a `whole_file` for `CLAUDE.md` and each rule without a `paths` field, a `description` for
each skill and agent. Each path counts once, so a file linked under two paths counts twice, running it high;
`.claude/commands` descriptions load too but are left out, running it low. Only project files count: imports,
session-start hook output, user-level instructions and rules, and other plugins' skills load too. `at_last_audit` is
the same count over the files the last completed audit's base commit held, read by today's rules, with links followed
as they stand now; `change` is the total since. Both are null, and `no_baseline` says why, on a first audit, outside
git, or when git lacks that commit. Raise a finding for a carrier whose text could load only when its work is in hand,
and for growth no carrier's work explains. `shipped_skill_descriptions`, when present, are the bytes the skills this
project ships load into every session of the plugin's users, so they are not in `total`; raise a finding on their
growth no skill change explains.
