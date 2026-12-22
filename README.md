# Harness Principles

<p>Built with ❤️ at&nbsp;<a href="https://realfast.ai"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/realfastAI/principles/main/images/realfast-logo-white.svg"><img src="https://raw.githubusercontent.com/realfastAI/principles/main/images/realfast-logo-ink.svg" alt="realfast" height="15"></picture></a></p>

[![Plugin](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fraw.githubusercontent.com%2FrealfastAI%2Fprinciples%2Fmain%2F.claude-plugin%2Fplugin.json&query=%24.version&label=plugin&prefix=v&color=e3120b)](#install) [![License](https://img.shields.io/github/license/realfastAI/principles)](LICENSE) ![Coverage](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/realfastAI/principles/main/badges/coverage.json) ![Specs](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/realfastAI/principles/main/badges/specs.json) ![ABC size](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/realfastAI/principles/main/badges/abc-size.json) ![Complexity](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/realfastAI/principles/main/badges/complexity.json)

**Tighter harness, longer running agents: trust the principles, loosen the supervision.**

When you've had to correct your agent, type this in Claude Code, with the plugin installed:

```
/principles reflect on how we just did this, evaluate my feedback and update the principles to reinforce it, so we run this better next time
```

Your agent changes every place it has mapped for the rule you corrected, and checks that they still agree. In a project new to `principles`, it writes the rule down and maps it first. Your correction is then in the files your next session reads, not lost in this conversation.

## What you can ask for

With the plugin [installed](#install), type any of these in Claude Code:

| When | Type | What you get |
|---|---|---|
| You had to correct your agent | the line above | The rule is changed in every file `principles` has on record as carrying it, so your next session reads it |
| Your rules live in many files | `/principles check whether our rules still agree` | You pick which rules to check. Your agent records where each one is written, shows where they disagree, and fixes each one or keeps it on a list of open findings |
| You want to know what fills a long session | `/principles turn on request logging, and give me the line to restart with` | A line to restart Claude Code with. After a few messages, ask [what fills the context](#see-what-fills-your-agents-context): the system prompt, tools or conversation |
| The same mistakes keep coming back | `/principles show me what keeps going wrong in our sessions` | Your agent asks to read this project's last 7 days of transcripts, then counts what repeats, such as tool errors and refused commands |
| Someone packaged a way of working that you want here | `/principles bring the principle in FOLDER into this project` | Your agent adds it where it finds this project needs it, and records what it left out. FOLDER holds a `principle.json`; `principles show-port-steps --help` names one that comes with `principles` |

## Why your agent drifts

Every time your agent goes off the rails, you add a line somewhere. A rule in `CLAUDE.md`. A note in a skill. A check in a hook. A few days in, the same rule lives in five places, worded five slightly different ways, and nobody, not you and not your agent, knows which one wins.

So you're forced to always watch your agent, because you can't trust it. That's harness drift.

https://github.com/user-attachments/assets/8bd9d6cb-893e-4422-86f0-ecad91af5aa9

`principles` gives your agent a map of every place each of its operating principles lives: `CLAUDE.md` and `AGENTS.md`, rule files, skills, subagents and hooks. When any of those places changes, it tells your agent which principle is affected and has it read them together, settle what disagrees and record the result. The CLI keeps the books; your agent does the judging. You do less babysitting.

## Who is this for?

You'll get the most from it when:

- a team of people and their agents use the same harness and repo to do their work, and need to establish shared SOPs that all of them follow;
- your agents _need_ to run for long stretches, and need their operating principles reinforced consistently across `CLAUDE.md`/`AGENTS.md`, rules, skills, subagents, hooks and all the rest of the context management vectors a harness provides.

If your project has a single `CLAUDE.md` or `AGENTS.md` at its root, `principles` is overkill. You can read that one file and keep it consistent yourself. Come back when your rules start to spread.

Here is one of *realfast*'s projects, where an agent answers which principles are in place, how many places carry each, and which findings are still open:

![An agent in Claude Code answering "what principles are in place already?" with a table of six mapped principles, the number of files carrying each, and their open findings](https://raw.githubusercontent.com/realfastAI/principles/main/images/principles-in-use.webp)

## Install

Claude Code is fully supported. In Codex, mapping and auditing from the shell work, but the plugin and the automatic reports have not been tried in a real session. Pi's package is not published yet; until it is, Pi can use the gem from the shell (not yet tried with the gem alone), with nothing automatic. [Harnesses](#harnesses) lists what works in each.

In Claude Code, add this repository as a plugin marketplace, install the plugin, reload your plugins, and start:

```
/plugin marketplace add realfastAI/principles
/plugin install principles@realfastai
/reload-plugins
/principles:principles
```

`/principles:principles` starts your agent mapping your project's principles. From there it follows what each result tells it, so you never need to learn the commands. `/principles` is its short form, as in the example at the top. The plugin also adds hooks that report which mapped places changed as each session starts and after each commit, and a `setup-ruby` skill your agent follows, asking you first, when no Ruby 3.4 is found.

From a terminal, or for another harness, install the gem instead. In Claude Code, the `!` prefix runs a shell command in your session:

```
! gem install principles
```

Then ask your agent to map your project's principles. It runs `principles list-principles` and follows what each result tells it, so you never need to learn the commands. `principles` needs Ruby 3.4, and finds one installed by rbenv when the Ruby on your `PATH` is another version.

**To update**, paste this into a terminal, from the project if you installed it for one, then type `/reload-plugins` in Claude Code:

```
claude plugin marketplace update realfastai && claude plugin update principles@realfastai --scope user
```

`claude plugin list` shows the scope you installed at, if it is not `user`. The gem updates with `gem update principles`. When your copy is too old to read what a teammate's copy wrote, `principles` tells your agent the line that updates it; a copy at 0.1.7 or earlier cannot, so update it this way.

## See what fills your agent's context

Each time you send a message, Claude Code sends the model the whole conversation again, with its system prompt, the descriptions of its tools and your instruction files. In a long session, much of that can be things the work no longer needs. Turn on request logging and your agent can measure it: how big the context was each time you sent a message, how it splits between the system prompt, tools and conversation, and, once your principles are mapped, how much of their text was in it. That narrows down what to cut.

Ask your agent in Claude Code:

```
Turn on principles request logging for this project, and give me the line to restart with
```

It gives you a line for your project, like this one. Exit Claude Code and run it in your terminal; `--resume` lets you pick up the same conversation:

```
claude --settings /path/to/your-project/.principles/request-logging/settings.json --resume
```

Only sessions started with that line are logged. After a few messages, ask your agent to run `principles show-context-budget --short` and help you decide what to cut. That command needs `jq`, a free tool that reads JSON.

Each logged request holds your whole conversation, the files your agent read and your account email. `principles` sends none of it anywhere: it stays on your machine, in a folder git ignores. A new log is limited to 2 GB; past that, the oldest requests are deleted when a session starts. To stop, ask your agent to turn request logging off, then restart Claude Code. What was logged stays until you ask your agent to remove it.

## The problem: harness drift

Your agent works the way its harness tells it to: `CLAUDE.md` files, rules, skills, subagents, hooks and the scripts they call. A team's operating principles, such as test first or never commit on a red build, each end up written in several of those files.

Then someone sharpens a rule in `CLAUDE.md` but not in the reviewer subagent. Every file still loads and nothing errors, but your agent now reads instructions that disagree. That is **drift**. Left to pile up, it becomes **debt**: the same rule at different strengths, stale exceptions, checks nobody remembers adding. No review catches it, because each edit looks fine on its own. The problem lives between the files.

## What `principles` does

- **Finds the principles you already have.** It surveys your guidance and shows which principles it carries, and where.
- **Maps each one.** A map names every place that carries a principle, and the part each place plays.
- **Catches drift.** `principles list-member-problems --short` names each mapped place that changed since its last audit, in a few lines made for a session-start hook.
- **Audits the places together.** Your agent judges whether they still agree. `principles` checks that every passage it cites exists, and records the result.
- **Makes debt deliberate.** Each finding is fixed, or recorded with whom it waits on.
- **Shows what to trim.** It points out rules stated twice, or loaded into every session when only some tasks need them.

`principles` never edits your harness and calls no model. Your agent reads and judges; `principles` keeps the books: what is mapped, what changed and which step comes next. Every result is JSON that names the next command. Maps and audits live in `.principles/`, committed beside your code, so your team shares them and their history.

## Why it matters

An agent working unsupervised is only as good as the guidance in its context, and nobody is watching when that guidance is wrong.

- **Context efficiency.** Every line the harness loads costs the agent attention, in every session it loads in. Mapping each principle shows where it is stated twice, stated stale, or loaded where it is never needed, so that text can be cut.
- **Context relevant to the task.** A principle can record when its work is in hand, such as only while specs are written. An audit then flags each place that loads into every session anyway.
- **No silent drift, no growing debt.** Each change to a mapped place is caught and checked against the others.

Together these lengthen the time, and widen the kinds of work, for which you can leave an agent running and still get great work.

## Example: one rename, three files

A project states its naming rule in three places:

```markdown
<!-- CLAUDE.md -->
Name every file and function for what it is. When a term changes, rename it everywhere in the same commit.
Settled terms live in `docs/glossary.md`.

<!-- docs/glossary.md -->
- **order**: a customer's request to buy, before payment.

<!-- .claude/agents/reviewer.md -->
Reject a term that is not in `docs/glossary.md`.
```

A teammate renames "order" to "basket" in the glossary alone. The one-line diff looks fine, but the reviewer will now reject every `order` left in the code. At the start of the next session, the agent runs:

```sh
principles list-member-problems --short
```

```text
express-intent	docs/glossary.md	e6aabd6	Rename order to basket	audit
```

`principles start-audit express-intent` hands the agent all three places together. It reports the contradiction, citing each passage, and either finishes the rename or records an open finding. The audit is a file you commit: `.principles/audits/express-intent.json`. A typo fix costs less: the agent acknowledges that one place, saying in a line why its meaning is unchanged.

## One principle, many places

Take express intent: every name says what the thing is and why it exists, and changes when understanding does. This means the agent renames things continuously, as the team's understanding changes, so that names stay current. In code it renames with a tool that changes every reference at once, such as `ast-grep` or an IDE's rename over MCP. A project's root and nested `CLAUDE.md` files, its glossary, design docs, a reviewer subagent and its README can all carry that one principle. Its map names them, so a change to one is checked against the rest.

## Commands

Your agent drives these; each result names the next.

```sh
principles list-principles          # where to start
principles list-candidate-files     # survey the guidance you already have
principles create-principle express-intent --description "Every name says what the thing is and why it exists"
principles add-member express-intent CLAUDE.md --section "Name things by intent" --role "States the rule"
principles start-audit express-intent
principles submit-answer REQUEST_ID --file answer.json
principles list-member-problems --short   # what changed since the last audit
principles list-open-findings             # findings still waiting
principles show-meta-principle-passage    # a passage for CLAUDE.md that keeps the agent checking
principles show-hook-setup                # hook entries that report changes as a session starts and after a commit
```

The hook entries run `principles report-at-session-start` and `principles report-after-commit`, which a hook runs, not the agent. In Claude Code, one more points your agent to `list-recurring-costs` after a resume or a compaction, once you let it read your transcripts.

`principles --help` lists every command, and `principles COMMAND --help` shows its steps. Each project keeps one `.principles/` at its root; `--project PATH` picks one, so projects in a monorepo stay independent.

## Harnesses

| What you get | Claude Code | Codex | Pi |
|---|---|---|---|
| Your agent maps and audits your principles from the shell, with the gem | Works | Works | Works; seen with our unpublished package, not yet with the gem alone |
| It finds the guidance files you already have | Works | Works | Works; not yet seen with the gem alone |
| It predicts which mapped files load into a session, and when | Works | Not built | Works; not yet seen with the gem alone |
| You install it as a plugin or package, with nothing to wire by hand | Works | Built, not tried | Built, not published |
| You start it by typing `/principles` | Works | Built, not tried | Built, not published; typed as `/skill:principles` |
| Your agent is told which places changed as a session starts | Works | Built, not tried | Built, not published |
| Your agent is told which places changed after each commit | Works | Built, not tried | Built, not published |
| A principle's first full audit runs in the background | Works | Built, not tried | Built, not published |
| Your agent is stopped once, to check good practice, before it first edits each kind of guidance file | Works | Not built | Built, not published |
| Your agent sees which costs keep recurring in its recent work | Works | Not built | Not built |
| You can log each request, to see what reached the model | Works | Not built | Not built |

- **Works:** seen working in a real session in that agent.
- **Built, not tried:** you can install it today, but we have no record of it working in a real session.
- **Built, not published:** it worked in real sessions, but you cannot install it yet.
- **Not built:** it does not exist for that agent.

All three share the same maps and audits, so a team can mix them.

**Codex** can be set up for the automatic reports in one of two ways: the hook entries `principles show-hook-setup` prints, or the plugin in the [public repository](https://github.com/realfastAI/principles). Codex runs a plugin's hooks only once you trust them, and the plugin does not put `principles` on Codex's `PATH`, so install the gem too.

**Pi** support is built for Pi 1.7.0. The package loads only in a project Pi trusts, started at the project's root, and its background audit needs `pi` on `PATH`. The loading prediction assumes the same kind of start, and covers the project's own files only. Pi and Claude Code can read different root files, so `principles show-root-entries` tells your agent which one each reads before it advises where shared guidance goes. `principles` cannot yet map a file inside an installed Pi package.

## Where it comes from

The project grows out of two practices developed through use: **express intent**, keeping names and definitions current as understanding changes; and **collaboration through agents**, helping people align on shared work through the agents they each work with.

`principles` is built at [*realfast*](https://realfast.ai), where it has kept the harnesses of our own projects consistent for the past couple of months.

## Issues

Report a bug or ask for a feature at [github.com/realfastAI/principles/issues](https://github.com/realfastAI/principles/issues).

## Licence

Principles is licensed under the [Apache License 2.0](LICENSE). Its [NOTICE](NOTICE) credits Sidu Ponnappa and Ontic Pte. Ltd. (realfast.ai) as copyright holders, and Apache 2.0 asks that every copy keep it.
