Look in the files that instruct agents: entry files, rules, skills, commands, subagents, procedures, prompts, and the
text hooks and tools print. A project that ships such files to others has them outside its own `.claude/`; they count,
and must stand alone, since those users never load this project's rule. Skip history, tests and generated copies.

Search the whole project for each kind's words, then read the passages found, not every file. Stop when each kind's
words have been searched. You need not map every place: in a large project, map the rule, whatever checks new text, and
the places users meet most. Write down each file or folder you judged and passed over, or did not read, and why: step 5
asks for them, so that the user knows what this port did not reach.
