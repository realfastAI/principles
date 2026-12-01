# Changelog

<!-- For agents: Follow [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/). As notable changes land, add entries under `Unreleased`, grouped as Added, Changed, Deprecated, Removed, Fixed or Security. Cite no task, decision or ticket numbers and link no ticket: the changelog is published, and they are not; commit subjects carry them. Curate changes rather than dumping commits.

Write each entry for the person deciding whether to upgrade: whoever runs agents with `principles` and pays for their context, time and supervision, or whoever publishes it. In one to three sentences:

1. Open with a bold lead naming the outcome that person gets, in their terms: less context or fewer tokens spent, fewer refused or repeated steps, a drift or mistake now caught, an agent that runs longer without someone stepping in, or a release that cannot go out broken.
2. Then say how they get it, naming the command or option they or their agent will use.
3. Give the measured effect as a plain comparison, such as "about a tenth of the bytes" or "one answer instead of one per principle", where the change or its commits measure it.

The agent's mechanics are the means, never the lead: do not open with "An agent no longer…". Leave refusal codes, field names and JSON shapes to the help text unless the reader must act on one; mark a breaking change "**Breaking:**", before or after the lead, and say what to change. Word a change with no user-visible effect for contributors. Claim only value the change or its commits show; never invent it. At release, use the actual version and `YYYY-MM-DD` date; never infer publication from a version bump. At the cut, each lead maps to a passed claim in the release file, `releases/<version>.md`, which is not published, or the lead is cut. Preserve released history.
-->

## Unreleased

## [0.1.6] - 2026-12-02

**0.1.6: `principles` catches what you used to catch by hand.** In 0.1.5 you still had to notice when guidance landed in a file that loads every session, when your agent edited a `CLAUDE.md` through the shell without reading how to write one, when a subagent Claude Code lists read "absent", and when a principle's name stopped saying what it does. 0.1.6 points your agent at the first two, stops reporting a listed subagent as absent, and gives you a command to rename a principle that has outgrown its name. It also counts the parts of each principle still without a name or a reason, and reads logged requests where your project wrote them.

### Added

- **Your agent reads how to write a kind of file before its first edit of one, even when it edits through the shell.** The plugin's hook already stopped a first edit of a `CLAUDE.md`, rule, skill, subagent or hook once per kind in a session. From this release's plugin, it now also stops a shell command that writes one, pointing at `principles show-carrier-practices KIND`; `principles show-hook-setup` gives the same hook to a project without the plugin. It sees only a command that names the file it writes, through `>`, `>>`, `tee`, `cp`, `mv`, `sed -i` or `ruby -i`. Each shell command now waits about 0.15 seconds for the check, and so far only this project has seen it stop a real shell write, with the hook wired from source; no other project has run it yet.
- **Rename a principle when its name stops fitting, without losing what its audits found.** `principles change-principle-id OLD NEW` moves the principle's map and audit record to the new name, so its completed audits and open findings carry over, and the old name is refused afterwards, naming the new one. Mentions of the old name in your guidance, tickets and commit history stay as they are, for your agent to change where it wants. It refuses while an audit's correction is unsubmitted. Its help names one gap not yet closed: a decision on an open finding that names, as where it was raised, a commit from before the rename is refused, so name one from after it.
- **See what a piece of guidance costs before you put it in a file.** `principles add-member` now says when Claude Code puts the file in your agent's context, such as "every session" or "each session that reads a file under releases/", how many bytes that costs each time, not yet counting files a `CLAUDE.md` imports with `@path`, and how many of them are the part you added, such as 857 of a 14,794-byte file. When the file loads every session or with files routine work reads, it asks whether a page read only by the procedure that needs it would serve that part instead. Its figures are checked, but we have not yet seen one change where guidance went.
- **See which principles still have parts with no name or no stated reason, and name the first in one command.** Where any part of a principle lacks one, `principles list-principles` counts the parts without a name and those without a reason beside it, and prints the `change-member-name` command for the first unnamed one, ready but for the name. It has been used on one other project so far; ours has no unnamed parts to try it on. Naming a part of a map that 0.1.4 or earlier wrote makes that map unreadable to 0.1.4 and earlier, so upgrade every copy that reads it first.

### Fixed

- **A subagent Claude Code lists to your agent no longer reads "absent".** `principles show-members-in-logged-requests` now counts a subagent file that one of your principles names as present wherever Claude Code's list of agents carries its description, as it already did for a skill's description. It reads only requests Claude Code has logged (`principles turn-on-request-logging`); with logging off, nothing reads present. It has counted correctly on real logs, but we have not yet seen the corrected count change what an agent did.
- **Requests you log for one project are read again, wherever Claude Code wrote them.** `principles show-logged-requests`, `show-members-in-logged-requests` and `show-context-budget` used to read only the folder shared by all your projects once any session was recorded there, so a project that logged into its own folder showed no sessions. They now read the project's own folder unless the shared folder holds one of its sessions, and `show-logged-requests` says which folder it read and what the other folder holds.

## [0.1.5] - 2026-11-30

**0.1.5: know which of your principles actually reach your agent.** Until now, a rule your agent merely opened looked exactly like one Claude Code loads into every turn, so a principle could look covered when it never reached the agent. 0.1.5 tells the two apart, shows what each turn's context is spent on, and asks every place a principle lives why it is there.

### Added

- **See whether a principle's text was loaded by Claude Code or only read by your agent.** `principles show-members-in-logged-requests` counts how each place's text arrived, such as `system 1, reminder 40, tool_result 3`: `system` and `reminder` mean Claude Code loaded it, `tool_result` means your agent read it. It lists places in the order their requests were sent, and labels each request a turn's first, a mid-turn request, a side request such as the summary while you're away, or unclassified, so a principle absent from a side request no longer reads as one that failed to load. While your requests are logged, a full audit names each place your agent only read and asks whether Claude Code really loads it. A mid-turn request is logged with only what it added, so a principle absent there tells you nothing, and a `system` count can include text your agent quoted from another agent's report.

- **See where your context goes before your agent does any work.** `principles show-context-budget` splits the first request of each turn into the system prompt, tool definitions, reminders and conversation, and shows how much of it your principles take; `--short` gives one line a session. It reads your whole request log, so it is slow on a big one: about 45 seconds on our log of 13,077 files.

- **Turn request logging on once, in your own settings, instead of with a flag on every launch.** `principles turn-on-request-logging --for-user` prints the lines to add to your own Claude Code settings, once your agent has asked you, and never writes them itself; other projects' requests are deleted when a session next starts in a project that uses `principles`. We have not yet checked it from the Desktop app or a signed-in launch, and an install without the plugin's hooks keeps no sessions.

- **Once an audit has shown it's worth it, your agent offers to keep your principles checked between audits.** A completed full audit asks your agent to put the question to you, with the reason: where no `principles` hook is wired, nothing notices an edit to a file a principle depends on until the next audit. Until you set it up, each new session adds one line of under 200 bytes while the plugin's hooks run; a gem-only install, or a project with nothing mapped, gets no such line.

- **Your agent reads how to write a kind of file before it first edits one.** The plugin's new hook stops your agent's first edit of a `CLAUDE.md`, rule, skill, subagent or hook once for each of those kinds in a session, with a short reason pointing at `principles show-carrier-practices KIND`, then lets the retry through. `principles show-hook-setup` gives the same hook to a project without the plugin. We saw this by running the hook directly, not yet in a live Claude Code session.

- **Every place a principle lives is now asked why it is there.** `principles add-member` refuses a new member without a short `--name` and a `--reason`: when that file puts the principle in front of your agent, and what would prove that wrong. Each full audit asks whether every reason still holds and every place earns its bytes; we have not yet seen one catch a wrong reason. **Breaking:** scripts that call `add-member` must pass both, and 0.1.4 or earlier refuses a map that carries a name or reason, asking you to upgrade, so upgrade every copy that reads it first.

### Changed

- **`principles list-member-problems --short` says what each row needs.** Before its commands, it prints a line for each kind of row it shows, saying which to acknowledge and which to audit again.

- **The plugin's skill no longer sends your agent to a file kind the command refuses.** Its checklist named a `hook` kind that `show-carrier-practices` rejects; it now names `hook_configuration` and `hook_script`, and its always-loaded description drops a word the reader could not unpack.

- **A teammate without `principles` is no longer told to run it.** The passage `principles show-meta-principle-passage` proposes for your `CLAUDE.md` asks for its checks only where `principles` can run and none of its hooks is wired, a checkout included.

### Fixed

- **Commands `principles` prints work when pasted, even under Bundler.** Run from a checkout with `bundle exec`, the commands it prints now start with `BUNDLE_GEMFILE=… bundle exec`, so a fresh shell runs them as you did.

## [0.1.4] - 2026-11-28

### Added

- **Request logging gets a folder git ignores before anything is written there, so a captured request, which holds the session's whole context, cannot be committed by mistake.** `principles turn-on-request-logging` sets up `.principles/request-logging/`, refusing and leaving nothing behind when git cannot confirm it ignores that folder, writes the launch file that asks Claude Code to write each request it sends there, and prints the `claude --settings` line to start it with, and the same line with `--resume` to keep your conversation; `principles turn-off-request-logging` empties it again and keeps every logged request. `principles show-logged-requests` shows each captured session's requests, files and bytes, the request files its index does not name, and when the newest request was written. A logged request holds your account email as well as the session's context. Claude Code writes each file readable by other local users, so the folder is made readable only by you. The result includes `explain_to_user`, a paragraph your agent gives you before you relaunch: what is logged, who can read it, its disk use, and how to clean up or turn it off. Known limit: scanning the logged requests takes longer as the log grows, about 17 s for one audit part at 3,300 requests, so prune it with `principles remove-logged-requests`.

- **Filling in a full audit's recent decision costs a few hundred bytes of context, not the whole audit record.** `principles show-audit ID --findings` prints the record's findings with its status, base commit and date, and those of the last completed audit an open record keeps, leaving out every member's assessment: 714 bytes instead of 17,826 for one record in this project.

- **A finding your agent fixes only in part is recorded as fixed, with the rest kept open, so the next audit does not judge the fixed half again.** In a correction, a fixed disposition may give `unfixed_part`: the problem still left, deferred or accepted with its reason. The audit record keeps the finding fixed and raises that part as a new finding of the same members, where before the whole finding had to be deferred. An unfixed part whose problem or reason is blank, or left as the correction's question prints it, is refused with the field to write, so no empty finding is recorded.

- **The members a large audit must judge are listed in one call, with no script to write.** `principles start-audit ID --part judged_members` prints the id of each member the audit judges, one a line, rather than leaving the agent to pull them out of the index, where each one's verdict sits on the line after its part.

- **See which of your principles' text actually reached the agent, rather than what was predicted to.** `principles show-members-in-logged-requests` scans the logged requests with `jq` and `rg`, opens with how many members have each status and what each status means, then gives each mapped member's reach: how many requests held its lines, its most bytes in one and the segments they were in, within a tool result on this project's 2,464 requests (`--short` prints one line a member). A member moved since it was mapped is named where it is now, beside the key it was mapped under. While requests are logged, `principles list-member-problems` names each member too short to find in one, with the `move-member` that widens it, so no member stays unmeasurable unnoticed. `--places`, or `--member KEY` for chosen members, reports where its lines were seen: the request, its `query_source`, the place in the request, the share of the member's lines there and their bytes. It prints no text from a request, refuses while the request-logging folder is not ignored by git, and asks you to install `jq` or `rg` when either is missing. A request it cannot read through is named with its reason rather than read in part or counted as holding nothing, and an empty string in a request no longer hides every string after it from the scan. A member that is a skill's frontmatter description is measured by its value, as the host lists it, so it no longer reads `absent` beside the host's own listing of that skill. It also says whether it read every captured request through, how many requests were `captured`, unreadable ones included, and how many strings it read, so a member reported absent is trusted only when the scan is complete; a full audit's `requests` and each `seen_in` count only the requests read through. Each place counts every occurrence of a member's lines and gives the byte offset of each, so text sent twice in one request shows its cost twice. The scan runs in well under half the time it took: 18 s instead of 42 s on this project's 971 captured requests.

- **A full audit now shows whether each of a principle's members reached the agent, and what it cost there. A principle whose text never loads, or loads into every request, is caught at the audit.** Once requests are logged, `principles start-audit ID` prints, for each member its request lists, those carried forward from the last audit marked `carried_forward`, how many captured requests held its text and the most bytes one request held, and asks your agent to weigh both. Until any is captured, it names `principles turn-on-request-logging`. The project's first completed full audit names it too, for your agent to offer you. A missing `jq` or `rg`, or a request-logging folder git might commit, is stated without stopping the audit. The part costs about 600 bytes plus about 120 per member, measured on this project's largest audit request. Its `detail_with` leads to one member's places with `show-members-in-logged-requests --member KEY`.

- **Old logged requests stop filling the disk and keeping stale copies of whole sessions' context.** `principles remove-logged-requests` deletes the request and response files the request index names for every captured session but the newest five, or as many as `--keep-sessions N` says. It also deletes request files the index does not name once they are older than every kept session's files. It keeps the index, the launch file and any file a kept session also names, and refuses before deleting anything while git does not ignore the folder.

- **Fixes to a `CLAUDE.md`, rule, skill, subagent or hook follow that kind of file's own practices, so a fix can leave the file leaner rather than heavier: in this project, one rule that loads on every code read fell from 917 to 544 bytes.** `principles show-carrier-practices KIND` prints a page of a few kilobytes for one kind of carrier, distilled from realfast's guides and marked by the host each point holds for, and nothing else: no note of its source guide or version, which an agent reading it could not act on. A full audit's `start-audit` request names, once for each kind its members are in, a short check of that kind's practices and its page's size, and once for them all the command that prints a page, beside the question rather than in it, so carried assessments still carry. The correction request that follows an assessment with findings names the checks for its findings' members' kinds, before the edit.

- **A rule your project carries in CI, a script or a hook is found by the survey, not only those under Markdown headings.** `principles show-candidate-outlines PATH...` outlines a requested GitHub Actions workflow by its jobs and steps, and a script by its `#` comment lines, where each says the rule it enforces, within the survey's byte budget.

- **A hub file mapped whole into several principles is caught as it is mapped, not after every edit to it has reopened each one.** When `principles add-member` maps a whole file that other principles already hold whole, by its path or a link, or makes two maps' members nearly the same (two or more shared, and at least two thirds of all their members), it names them and asks whether each should hold only the passages that carry it or the principles are one, to be joined.

- **One member can be recalled in one call.** `principles show-principle ID --member M` prints that member alone: its role, place, check, lines, freshness, last assessment and any acknowledgement since, about a sixteenth of the whole principle's output on a large one.

- **A rule your project relies on from an installed Claude Code plugin is now held with your own, so a plugin update that changes it is caught and audited instead of drifting unseen.** `principles add-member ID PATH --plugin NAME@MARKETPLACE --role ROLE` maps a file inside an installed plugin, read-only, pinning the text it had. `list-member-problems` lists it as changed only when its text changes, not on every version bump, and a full audit then judges it with the project's own members; a fix is made on the project's side, never in the plugin. Where a teammate lacks the plugin, its members are reported as unresolved with the reason and the rest of the project's principles still report. After a commit, the report counts such a member apart, as one no commit changes. `add-member --plugin` maps a whole file and refuses `--query`, `--section`, `--starting-at` and `--ending-at`; only a user-scope plugin install is read outside its own project.

### Changed

- **A completed audit's result and default commit subject now say which findings wait on a decision and which the owner accepted.** `principles submit-answer` lists them as `deferred_findings` and `accepted_findings`, and its default commit subject reads "N resolved, N deferred, N accepted", where both were counted together as open. **Breaking:** anything reading `open_findings` from a completed result reads those two fields instead.

- **Deciding whether an earlier finding still holds takes one read, not two.** A full audit's `principles start-audit ID` now gives each prior finding's reason beside its action, which for an accepted finding is the owner's ruling, where before the agent ran `principles show-audit ID --findings` to find it. It costs the reason's own bytes: 292 on a request of about 29 KB with two accepted findings in this project.

- **For contributors: a command that deletes files cannot ship without naming them.** The build now fails when any `remove-` command leaves a file it deleted out of its `removed` list, so your agent can check what was deleted rather than trust the command's name.

- **A full audit no longer prints the whole text of a large file it is not judging.** `principles start-audit ID --part members/ID` gives a whole-file member the audit carries forward a `text_part` instead: the command that prints its text and that text's size, so the agent reads it only if it chooses to, or, when a fact says to judge it again, reads it whole if it does. On this project's largest member that part fell from about 52 KB to under 6 KB. A whole file the audit judges names the same part and says to read it whole as a step of the judgement; when its text changed, its part shows only the changed lines, not the whole file again, and leaves even those out once they would pass half the file.

- **A deferral raised again keeps where it waits.** A correction template for a finding raised again from an earlier deferral starts with that deferral's recorded time and who it waits on, so they are not retyped.

- **Editing a map prints only what changed.** `principles move-member` and `principles change-member-role` print the changed member, not the whole map, about a tenth of what they printed on a large principle. `principles remove-member` prints the id it removed and how many members are left, where it printed every remaining member: 7.9 KB on a 17-member principle.

- **An acknowledgement's repair is the step that clears it.** A `check_result` on a member with no check is refused with a repair that removes it, and `principles list-member-problems --short` says to acknowledge last a member whose check is that command itself, naming only the members to settle first.

- **An open correction is resumed, not started over.** `principles start-audit ID` on a principle whose correction is still open names `principles show-open-correction ID` as the way back to it.

- **An acknowledgement can be filled with no script.** `principles start-audit ID --member M --as template` shows each member's role beside its slot and the exact `submit-answer` command for the answer.

- **A session with the plugin runs the member check once, not twice.** The passage `principles show-meta-principle-passage` proposes for CLAUDE.md and AGENTS.md now says it is for installs without the principles hooks.

- **A shell call that commits nothing no longer starts Ruby.** The plugin marks each Bash call before it runs, and after it checks in the shell alone whether HEAD moved, in about 10 ms, starting `principles` only when it did.

- **A member whose file is only on another local branch is not pushed toward removal.** When a missing file is on a local branch not yet merged, `principles list-member-problems` names that branch and offers to keep the member until it merges.

- **A deferral recorded with no write-up learns it may point at an issue.** Its repair names both forms, `{"url": …}` and `{"path": …, "heading": …}`.

- **A prior finding can be decided from the audit template alone.** `principles start-audit ID --as template` shows each prior finding's problem beside its decision.

- **An acknowledgement says which findings it leaves open.** After one is accepted, for one member, several, or one across principles, its result names the open findings on those members and the full audit that decides them.

- **`principles add-member --help` says what a check's exit status means:** a `--check` passes when it exits 0 and fails on any other exit.

- **`principles add-member --help` gives its flags right after what the command does,** not after four thousand bytes of explanation.

- **`principles show-principle` leaves out when each member file loads unless asked with `--loads`,** about a sixth shorter on a large principle.

- **No hook setup is offered before a principle is mapped.** `principles show-meta-principle-passage` makes that offer only once a map exists.

- **A missing file costs its repair once.** `principles list-member-problems` gives a missing file's repair beside the file, not again on every member it held.

- **Each session starts with shorter, clearer lines from `principles`, each with one thing to do, and your agent stops raising at every session start open audit findings it could act on itself.** The open-findings line `principles report-at-session-start` prints says to act on each finding that waits on the agent, such as its own session, a task or a ticket, and to raise in its first reply only those that wait on a person or on no one; it counts the same findings after a resume as at startup, and no longer prints git's `user.name`. The first-audit line asks once to hand the audit to a background subagent, at about two thirds of its length, and the after-commit line names only `principles list-member-problems --short` to run before the next commit.

- **Mapping a file other principles' members already share costs nearly a quarter less context.** `principles add-member` says once what an edit reaches when members elsewhere span or lie within the new member's lines, rather than once for each of them, since `mapped_elsewhere` already names each: mapping a script eleven other members share printed 7,367 bytes instead of 9,625. When one add both maps a file other principles hold whole and makes two maps' members nearly the same, it asks whether to scope or join them once, not twice in a row.

- **The commands that log each request name what they do: Claude Code logs the requests, and `principles` only switches its logging and reads what it wrote.** They are `principles turn-on-request-logging`, `turn-off-request-logging`, `show-logged-requests`, `show-members-in-logged-requests` and `remove-logged-requests`, and they write only in `.principles/request-logging/`, whose launch file is `settings.json`. No release shipped their earlier context-snapshot names. **Breaking:** if you turned capture on running `principles` from source, run `principles turn-on-request-logging` again and relaunch with the `claude --settings` line it prints, which names the new settings path; to keep earlier captures, first `mv .principles/context-snapshots .principles/request-logging` and rename `capture-settings.json` in it to `settings.json`. **Breaking** for a reader of `show-members-in-logged-requests`' JSON from source: its completeness count `requests` is now `captured`, and by default it prints each member's reach, with places only under `--places` or `--member KEY`.

- **A full audit's request, part by part, and submit-answer no longer wait on the scan of captured requests.** Only the whole request, its `logged_requests` part and its index read them; `start-audit ID --part question`, `--as template` and `submit-answer` take about a second here instead of five.

### Fixed

- **A completed audit that changed nothing no longer sends your agent into a second full audit.** The result of `principles submit-answer` asks for the principle's audit again only when one of its members changed during the audit, where before every completed result ended with that request.

- **Adding the first keeping member to a project that already maps its own principles now leads straight to the keeping audit, instead of sending your agent back to find a first principle.** `principles add-member sticking-to-your-principles` ends with the `start-audit` command for it whenever another principle is mapped, as `show-meta-principle-passage` already did; a project with no other principle still hears to map one first.

- **An answer saved where a request said still submits after a commit lands in between.** The file `start-audit` and `show-open-correction` name for an answer is now named by its principle and phase alone, so a request printed again after HEAD moved, with a new request id, saves to and submits from the same file as the first.

- **The after-commit report no longer says a shell call made commits it did not make.** It now says the members it names changed since their last record, which stays true when it repeats a commit made just before a call that committed nothing.

- **Two members checked by `list-member-problems --short` in different principles no longer block each other.** It offers them as one acknowledgement across their principles, last, which can pass.

- **A crash at session start is no longer reported as a missing Ruby.** The session-start hook names the exit status and the command that shows the error, and asks for Ruby only when none was found or it is too old.

- **A commit in a scratch clone no longer raises a member notice.** The after-commit hook reports only commits in the session's project and its worktrees, not in any other repository a shell call commits in.

- **A large audit read part by part keeps one request and one answer file while other work lands.** The request id of `principles start-audit ID` and its `--part` calls now changes only when a commit changes the map or a file the audit reads, not on every commit.

- **A part name copied from the audit index works as printed.** `principles start-audit ID --part NAME` now accepts a name exactly as `--part index` prints it, quotes and all, so a name with spaces is no longer refused.

- **The `principles` skill no longer asks to be loaded after every commit to a mapped file.** Its always-loaded description drops that trigger, leaving `principles list-member-problems --short` as the one step after a commit, and is 41 bytes shorter.

- **One command to start a principle's first audit, not two.** Before a principle's first full audit, `principles list-member-problems --short` no longer also prints a second line asking for a full audit of its changed members.

- **A passage of a YAML file mapped by an indented key gets an id you can type and read.** `principles add-member --starting-at` quoted with a leading indent, such as `"  gate:"`, stores the opening without it when the rest still names one place, so the member's id is `ci.yml@gate:` rather than one with two hidden spaces; members already mapped keep their ids.

- **A rule written as a script's comment can be mapped from its outline in one step.** `principles show-candidate-outlines` prints each whole-line comment of a script or hook in full, where it cut each at about 60 characters, so a line could not be quoted as `--starting-at` without opening the file. Its question no longer says such files show their path and size alone, and a Ruby file's magic comments, such as `frozen_string_literal`, are left out. Past 20 comments or list items under a heading, the outline says which lines hold the rest, as it already did for the outlines the byte budget cut, so the agent reads only those lines instead of the whole file. Such an outline is named under `outlines_cut` too, where before only an outline the byte budget cut was, so a shortened outline is never taken for the whole.

- **`principles move-member --help` says that `--ending-at` alone is refused, so your agent gives the passage's opening again instead of learning it from the refusal.**

- **Audit answers land in your project's ignored `tmp/` folder whenever git ignores what is saved there, not only when it ignores the folder itself.** A project whose `.gitignore` ignores `tmp/`'s contents but tracks a file inside it, such as `/tmp/*` beside a tracked note, had its answers sent to the system temporary folder; `principles` now asks git about the answer file's own path.

- **An acknowledgement's answer file keeps one path, so a saved answer is not left behind under another name.** `principles start-audit ID --member …` names it `principles-ID.acknowledgement-answer.json` for one member or several, where several members' requests said `acknowledgements`.

- **An agent filling a full audit's answer on its own knows why each member is judged afresh rather than carried.** `principles start-audit ID --as template` now names each fresh member's `judge_because`, such as `text_changed` or `not_assessed_before`, in its slot, as the whole request already did: about 30 bytes a judged member. The answer may send it back or drop it.

- **A fix to a member's role or check is declared on the first try, not after a refusal.** The correction that `principles submit-answer` prints now shows `changed_map_entries` in its answer guide and in each finding's template, the field the refusal of an undeclared map change asks for.

- **A clean check now says so, so your agent no longer mistakes silence for a run that failed to print.** When `principles list-member-problems --short` has nothing to report, it prints one line on stderr, such as `Nothing changed (131 members).`, about 30 bytes instead of none; stdout stays empty for a hook or script that acts on its rows, and the session-start output is unchanged.

- **`principles list-member-problems --help` states that it exits 0 while a newly added member waits for its first commit,** as when a change waits on an upgrade or its plugin is unresolved, so a hook or script reading its exit status knows what 0 means.

## [0.1.3] - 2026-11-24

### Changed

- **Answer files land in the project's own ignored scratch folder when it has one, not a system temporary folder the agent may not be able to reach or find again.** When the project has a `tmp/` folder that git ignores, every answer file a printed next step names, from `principles start-audit`, `principles submit-answer` and `principles show-first-audit-brief`, is in it, where each named a system temporary folder; a project with no ignored `tmp/` keeps the temporary folder. The steps now say the file is kept out of git rather than outside the project, and the first-audit brief says to keep it at the one path named and nowhere else.
- **Choosing a finding's action in a correction means replacing a few words, not a long sentence.** Each disposition's `action` in the correction's answer, as `principles show-open-correction` and `principles show-answer-check --as template` print it, now reads "For F1: fixed, deferred, accepted or disagreed", and the answer guide `principles submit-answer` prints with the correction shows what each action adds. Each finding's action takes 57 bytes instead of 373, so a one-finding correction template takes 721 bytes instead of 1,037. An answer still holding an earlier release's long placeholder is refused as unchosen, as before.
- **Acknowledging several edited members fills each slot with a file-edit tool, with no script.** In `principles start-audit ID --member MEMBER --member MEMBER --as template`, each member's placeholders now name its entry by position, such as "M2: true only if it still says the same thing" and "M2: why, in one line of your own", where each repeated the member's full id, long and often holding quotes, that an edit had to quote exactly; the id stays the entry's key. A four-member template with long ids takes 1,104 bytes instead of 1,608. An answer still holding a placeholder, as this or an earlier release printed it, is refused as unanswered, as before.

### Fixed

- **A member widened over lines its file already held is no longer described as an edit that inserted a line.** After `principles move-member --ending-at` stretches a member over existing text, `principles start-audit ID --member MEMBER` now says in the template that the member's span grew over lines its file already held, which may add a rule, where it said the change inserted a line though the file's text had not changed.

## [0.1.2] - 2026-11-24

### Added

- **A full audit now asks whether each rule its principle states is enforced, and whether each enforced rule is written down.** `principles start-audit ID` asks the agent to judge from the members' roles and text whether a check, hook or CI step enforces each rule, and to raise either gap as a finding, where a map holding only statements often went unremarked. It adds about 180 bytes to each full audit's request, and members judged at the last audit still carry their assessments forward.

- **Looping over the mapped principles takes no script.** `principles list-principles --lines` prints each principle's id alone, one per line, ready for a shell loop, where an agent pulled the ids out of the JSON listing with a script of its own.

### Changed

- **A release needs its publisher only to type the RubyGems one-time code.** `bundle exec rake release:prepare` does everything slow: the gate, the tag, the public copy, and the gem built and checked. Then `bundle exec rake release:publish OTP=<code>` uploads the gem the moment the code arrives. After that it pushes, publishes the plugin through a merged pull request and commits the next patch, where nine closing commands were once run by hand. A stopped step resumes on a rerun, and a refused or expired code uploads nothing. **Breaking:** `RELEASE=1 bundle exec rake release` no longer publishes; `bundle exec rake release` is the dry run.

### Fixed

- **A finding written up in an issue is pointed at by its link, with no stub file in the project.** A deferral's `recorded_at` in `principles submit-answer`, from a correction, a full audit's kept finding or `start-audit ID --open-findings`, now takes `{"url": "https://..."}`, where a link was refused. A link that is not a whole https one is refused with how to give one. `principles list-open-findings` reads nothing at the link, and never reports it lost. A record holding a link can be read only by this release or later: an older copy refuses it as newer, so leave it as it is.
- **A deferred, accepted or disagreed finding is no longer refused for a reassessment its template invited.** The correction's answer, as `principles show-open-correction` prints it, now leaves each `reassessment` null, which only a fix replaces, where it printed a sentence that any other action had to send back word for word.
- **A first audit run in the background knows where its answer file may not go, even in a worktree inside the repository's own folders.** The brief that `principles show-first-audit-brief ID` prints now names the project's root as the place no answer file may go, where it said only "never in the project".

## [0.1.1] - 2026-11-24

### Changed

- **A session starts about four times faster in a project with a long history.** `principles report-at-session-start`, which the session-start hook runs, and `principles list-member-problems` now read the files at each commit through one git process and every map's history in one walk, where they started a git process for each. On a project of 5,235 commits and 14 principles, each took about 3.4 s and now takes under 0.9 s, with the same output.
- **A first survey proposes principles, not one map per rule, and its follow-up questions come one at a time.** `principles list-candidate-files` now asks the agent to group rules under the intent they serve, split a hub file such as a CI workflow by passage, pair a rule with what enforces it, and map a lone rule as a member rather than a principle. What it asks after the table is a numbered list, the first offering to map every principle at once. The `/principles` skill defines a principle, member, rule, map, audit and finding in the same words.

## [0.1.0] - 2026-11-23

### Added

- **Changing whom an open finding waits on, its action or where it is written up costs one short request and answer, not a full audit.** `principles start-audit ID --open-findings` lists the principle's open findings, and with `--as template` prints an answer naming each by id alone, headed by each field a decision may give and what it means, including that a deferred finding may be left waiting on no one named and that the note itself may be kept or deleted, so filling it needs no search through the request and no guess; give only what changed of each, with a one-line reason, and `principles submit-answer` keeps each change beside its finding. On a principle with two open findings the request is about 5 KB, where its full audit's is about 28 KB.
- **A survey can read just the guidance a new search path adds.** `principles list-candidate-files --only GLOB`, repeated for more globs, lists only the files those globs match, leaving out the files hosts load by convention and the recorded search paths, so a second survey costs what the new files cost rather than the whole project again. `principles add-guidance-search-path` now prints that narrower survey for the glob it added. On a project of 25 guidance files with three new paths holding 17 more, one `--only` survey of the three costs about 11.6 KB, where surveying the whole project again cost about 27.6 KB. The survey's help now says each outline is a flat list of lines, headings and their list items, so reading one needs no guess at nested keys.

### Changed

- **An acknowledgement request says what it asks before the members' text, so the agent finds its question without reading it all or scripting it.** `principles start-audit ID --member A`, for one member or several, of one principle or several, now prints its question at the head of its context, before each member's change. On a three-member request of about 8.3 KB, the question starts at byte 169, where it started at byte 5,690.
- **A full audit answer refused because its map changed says what changed, so the agent no longer guesses which of five causes to undo.** When the map was changed and committed after `principles start-audit ID` printed the request, `principles submit-answer` names each change, such as a member's role as it was and is now, where it listed every input a request depends on. Its repair keeps the answer: copy the new request's id and basis into it and judge again only the members whose entry changed, or change the map back and submit it unchanged, where it said to start over.
- **A full audit's request says how large each of its parts is, so the agent chooses what to read without a script.** `principles start-audit ID` now opens with each part's name, as `--part` takes it, and its bytes, the sizes `--part index` lists. On a principle of 15 members that adds about 1.6 KB to a 37 KB request.
- **A full audit's guide to the answer's shapes reads without a script.** `principles start-audit ID`, and its `--part answer_guide` and `--instruction answer_guide`, now print each example the agent copies into its answer compact on a line of its own, where it ran several levels deep with no indentation to show where each one ended. The guide prints in about half the lines, with the same fields.
- **Breaking:** **The refusal of a decision on open findings now says what it refuses.** `principles start-audit ID --open-findings`, and `submit-answer` for its answer, refuse a principle with no completed audit, or with one left open, as `cannot_decide_open_findings` where `--write-ups` refused it as `cannot_repoint`; an agent or script matching on `cannot_repoint` should match the new code.
- **Breaking:** **An audit record that holds a decision on open findings is read only by this release or later.** Such a record is written in format 3, which 0.0.11 and earlier refuse to rewrite rather than drop the change, so everyone sharing a project's `.principles/` should upgrade together.

### Removed

- **Breaking:** **The old way to repoint a moved write-up is gone, and its refusal names the new one.** `principles start-audit ID --write-ups` is refused, printing the `start-audit ID --open-findings` command to run instead, which points a moved write-up again as it did and changes a finding's wait and action too.

### Fixed

- **An agent that edits a mapped rule is told to commit it before auditing, not sent into a refusal.** When a member's file, or its map, differs from the last commit, `principles list-member-problems`, with or without `--short`, now opens its next step with the files to commit, since `start-audit` audits only committed text and refused them until then.
- **An answer saved from one shell is no longer missing when another submits it.** Every step that says to save an answer to fill, from `principles start-audit ID`, `show-answer-check` and `show-first-audit-brief ID`, now names one file by its full path in the temporary folder that run of `principles` was given, in both the save and the `submit-answer` command, where it said "under $TMPDIR", which a sandboxed and an unsandboxed shell in Claude Code read as different folders. A path printed by a sandboxed run works from both shells; one printed by an unsandboxed run is outside the sandbox, so a sandboxed shell is refused writing there, rather than finding the file missing later.
- **A first map no longer takes one line of a wrapped list item for the whole without saying so.** When `principles add-member` is given `--starting-at` with no `--ending-at` in a Markdown file, and the paragraph or list item that line is in runs on, its result names the item's last line and asks whether the member is all of it, where it mapped the first line silently and the shortfall showed only later in `show-principle`'s line numbers.
- **A full audit sees each change made to an open finding since the last one before it decides the finding.** `principles start-audit ID` now lists, beside each prior finding, every change made since its record, to its wait, action or write-up, with its old value and why, where the auditor saw only the new write-up pointer and the record then dropped the move unread.
- **An audit asking for several parts that turn out empty learns which ones they were.** `principles start-audit ID --part A --part B` now names each empty part in its `part_empty` line, in the order given, where two empty parts printed one unnamed `part_empty` line and the agent had to rerun each part alone to find out which.
- **An audit reading several members at once gets every one it names, not just the last.** `principles start-audit ID --part members/A --part members/B` now prints each member named in one `members` list, in the order given, where it printed only the last one and dropped the others without a word.
- **A broken answer file costs a short refusal, not the rest of the file echoed back.** When `principles submit-answer` or `show-answer-check` cannot parse an answer, such as one holding a raw line break in a string, its `unparseable_json` message now quotes the first 60 characters from where the parser stopped, with any line break written as `\n`, and counts the bytes left out, instead of the whole rest of the file: about 1.4 KB for one answer. It names the line and column where the json Ruby runs gives them; Ruby 3.4's own json does not.
- **A write-up kept outside the project, such as a tracker comment, now stays findable from the audit record.** When an audit asks for each finding to be fixed or recorded, it now says the record keeps each disposition's reason, which `principles list-open-findings` prints, and to give an outside write-up's link there, where it said the reason was not kept, so an agent left the pointer empty and the link was lost.

## [0.0.11] - 2026-11-22

### Changed

- **An audit reads the parts of a request it needs in one call, with no script to stitch them together.** `principles start-audit ID --part A --part B` prints each part named, in the order given, under the request's one `request_id`, instead of one call per part, and beside `--as template` each member's slot named in one `member_assessments`. `--part response_template`, the bare answer to save as it stands, is refused beside another part.
- **Checking a principle's changed members reads only what decides the next step, with no script to pull the fields out.** `principles list-member-problems [ID]` now gives each changed member's id, state, baseline and the command that clears it without the list of commits that changed it, one entry per commit; `--history` adds that list back when your agent needs it.
- **A session start costs the same whether one principle's audited rules changed or several did.** When more than one principle has changed audited members, `principles report-at-session-start` prints one line counting them, with `principles list-member-problems --short` to list them, instead of a line per principle: 208 bytes for any number of principles, where four printed 747. A single principle's line is as before.
- **A member named by its heading or passage alone is one command away from the right id, not a trip through `show-principle`.** When `change-member-role`, `change-member-check`, `remove-member-check`, `move-member` or `remove-member` is given text that exactly one mapped member's id ends with, after its `#` or `@`, the refusal names that id and starts its repair with the same command run on it. Nothing runs on the guess itself.
- **Your agent fills a full audit's answer with its own file editor, with no script to unwrap or escape it.** `principles start-audit ID --part response_template` now prints the answer bare, ready to save and submit as it stands, and the request and its `--part index` say to save it to a file outside the project, fill it there with the agent's file-edit tool rather than a shell heredoc, and submit that file, naming the only three characters JSON escapes. The line adds about 420 bytes to each full-audit request. A correction's next step says the same of its dispositions, saved from `show-open-correction`, and an acknowledgement request, for one member, several or members across principles, now has a next step too, saving the answer `--as template` prints, and its refusals send the agent back to that saved answer rather than to the request.
- **Each member's slot in a full audit's answer is its own, so a file editor's one-match replace fills one slot at a time.** Every judged member's assessment placeholder now names its member, and an answer that leaves any member's placeholder in a slot, its own or one pasted from another, is refused as left as printed. A correction's dispositions do the same, each one's action, reason and reassessment placeholders naming its finding, and so does each member's entry in an acknowledgement's answer.

## [0.0.10] - 2026-11-21

### Changed

- **Your agent raises open audit findings that wait on you in its first reply, instead of skimming past them.** The open-findings line `principles report-at-session-start` prints now names the oldest finding waiting on someone and what it needs, states git's `user.name` for the agent to judge whether that is you, and says to raise each in the first reply, since nothing else will. On this tool's own repository the line is 30% shorter than before.
- **You see how long the oldest finding has waited on you, so a stale one stands out.** The open-findings line `principles report-at-session-start` prints says "open N days" beside the oldest finding it names, as it did before the line was rewritten, for 15 more bytes.
- **Your agent deals with changed audited rules before starting your task, instead of leaving the notice for later.** Each line `principles report-at-session-start` prints for a principle whose audited members changed now says that its audit no longer covers them, and asks the agent to run `principles list-member-problems ID` before your task, to acknowledge the edit or audit again. The closing line that pointed at those commands is gone.
- **The README opens with a 51-second video of what principles does.**
- **The tagline now reads "Tighter harness, longer running agents: trust the principles, loosen the supervision."** in the README and the gem summary, and the gem description says what the README says of harness support: built for Claude Code, Codex partly supported, Pi after that.

### Removed

- **Each session starts 110 bytes lighter.** `principles report-at-session-start` no longer restates the meta-principle line; it prints only lines naming a fact and a command.

## [0.0.9] - 2026-11-21

### Added

- **One command answers "what principles are in place, and what is each still waiting on?"** Run `principles list-principles --open-findings`: each principle's row adds its open findings, one line each, saying whom it waits on and how long it has been open, so an agent no longer joins `list-principles` with `list-open-findings` in a script. Without the flag, `list-principles` prints as before, about a fifth smaller than with it.

- **Install `principles` in Claude Code from its public repository.** Run `/plugin marketplace add realfastAI/principles`, then `/plugin install principles@realfastai`. The plugin's hooks report which mapped places changed as each session starts and after each commit, and its `setup-ruby` skill installs Ruby 3.4, asking you first, when none is found. The gem stays the install for a terminal or another harness.

### Changed

- **The public repository's README now shows its images.** For publishers, every file under `images/` is published byte for byte at the same path in the public repository, and never added to the gem, so both READMEs share one copy. The leak check still reads an SVG as text, and leaves a binary raster image unread, since its compressed bytes can spell a refused word by chance.

- **A release can no longer stop half-done on an unclean public checkout.** For publishers, `bundle exec rake release`, the dry run included, now refuses before the gate and before tagging when the public repository's checkout has uncommitted or untracked files. It names each file and says to commit or remove them there.

- **The gem you install is built from the public repository's commit, so it matches the source you can read there.** Each release commits its public copy first, builds the gem from that commit, dated by it so a rebuild is byte-identical, and only then pushes; for publishers, `bundle exec rake release` checks before any step that the gem builds and installs from that copy, and a stopped release finishes by running it again, uploading nothing RubyGems already serves.

- **Licence scanners now recognise `LICENSE` as the Apache License 2.0.** It is the text exactly as Apache publishes it; the copyright line stays in `NOTICE`.

## [0.0.8] - 2026-11-20

### Added

- **A principle you mapped but never audited gets its first audit without crowding your session's context.** While any principle has no full audit, `principles report-at-session-start` adds one line, under 300 characters, that counts them and asks your agent to tell you and start one background subagent to follow `principles show-first-audit-brief`. The subagent picks a principle from that list and follows its brief, about 1.5 KB: it keeps its answers in one file under `$TMPDIR`, never in your project, commits nothing, edits no guidance, and returns at most 600 bytes for the session to relay at its next pause, a line for each finding that needs you and the offered commands without their long paths, where an audit read inline costs the session tens of kilobytes. If a subagent cannot be started, or `principles` would ask your permission, the agent offers the audit to you instead. After a resume or compaction the line gives only the count, so a second subagent is not started, and once every principle is audited it prints nothing. Whether a session starts the subagent unasked is not yet tried in a real session.

- **Your company can adopt `principles` without a legal review.** The gem is now licensed under the Apache License 2.0, where it had no licence and so granted no right to use it; it ships `LICENSE` and a `NOTICE` crediting Sidu Ponnappa and Ontic Pte. Ltd. (realfast.ai) as copyright holders, which every copy keeps.

- **A gem install without the plugin now catches drift between audits too.** `principles show-hook-setup` prints the hook entries, for Claude Code's `.claude/settings.local.json` and for Codex's `.codex/hooks.json`, that run `principles report-at-session-start` as each session starts and `principles report-after-commit` after each shell call, so the agent hears which mapped places changed as the plugin's hooks tell it. Your agent writes them once you agree, and a completed first audit offers the command. The Codex entries are not yet tried in a real Codex session. When the `principles` on PATH is not the one you ran, it says so before the entries, naming any other version first there and whether that copy runs both report commands, asked of it directly, so you never paste entries that would print a failure line in every session. To remove them, delete the entries whose command starts `principles report-`. Each host's block says why it is offered, Codex's because `.codex/` exists when the project has one.

- **An audit reads a short member's change without the rest of its file's edits.** For a section or passage judged again, `start-audit`'s `read_the_change` now names `git log -L` over the member's own lines since the last full audit, in place of the whole file's diff, and so does a one-member audit's, `start-audit ID --member M`, since the member's baseline; a whole-file member, or one whose file moved, keeps the diff. On this repository's root `CLAUDE.md`, two one-line members' commands print about 3.6 KB and 1.4 KB where the diff printed 33 KB.

- **Your agent can audit a large principle in small reads, with no script and no member file opened, at a fraction of the context.** Every full-audit request from `start-audit ID` opens with `read_in_parts`, naming `start-audit ID --part index`. The index lists every part with the bytes it prints, each instruction and the answer to fill among them, printed as the whole request prints them, says which members this audit judges and which it carries forward, and ends with `answer_with`, the command that submits the answer, and a next step asking for every part but a carried member's, which your agent may skip unless it chooses to judge that member again. `--part NAME` prints one part alone, such as `prior_findings`, `members/ID` with that member's text, or `response_template`; `--instruction FIELD` prints an instruction whole; and `start-audit ID --as template --part members/ID` prints one member's slot of the answer. All the next step asks for costs no more than the whole request: about 11.4 KB against 11.8 KB on a five-member audit carrying every member with three prior findings. On this repository's sticking-to-your-principles audit the index is about 3 KB where the whole request is 39 KB; on its largest principle a typical member's part is about 4 KB and its slot under 1 KB.

- **Your first map no longer misses a project's Codex guidance.** `principles list-candidate-files` now lists Codex's skills in `.agents/skills`, its hooks file `.codex/hooks.json` and its custom agents in `.codex/agents`, beside the Claude Code files, and names each one git does not track, so your agent asks you about it before mapping. A skill whose entry file is spelt `skill.md`, or in any other case, is listed too, with its spelling stated, since a case-sensitive host may not load it. A project without them gets a slightly shorter survey: 30 bytes fewer on this repository.

- **Correcting a full audit costs fewer tokens and no hand-copying.** `show-answer-check REQUEST_ID --file FILE --as template` prints the correction's answer alone, ready to redirect to a file and fill, as `start-audit --as template` does for the assessment; plain `show-answer-check` no longer prints a copy of the answer that `submit-answer` printed again, 1,299 B less in one session's result.

- **A change to a member several principles map is acknowledged once, not once per principle.** `start-audit A B --member M` asks for one answer, judged once for every principle, and `submit-answer --file FILE` moves the member's baseline in each principle's record; `list-member-problems --short` now offers that one command where it printed one per principle. A member the principles check with different commands is refused, naming each principle's own command.

- **Changing a rule the project holds no longer misses a place that carries it.** Asked through `/principles` to change such a rule, such as a template its CLAUDE.md sets, the skill finds the principle with `principles show-principle ID`, edits every member, and repeats `principles list-member-problems --short` until it exits 0, where the agent had to find that route itself.

- **Correcting a full audit no longer drives your agent to a script, and a lost correction no longer means submitting the assessment again.** `principles show-open-correction ID` prints the open correction's answer alone, from the open audit record, in git or outside it and after fixes too; the correction's `next_action` names it, so your agent saves it to a file, edits only the dispositions by hand and submits that file. The correction's recovery note now names that command, where it named a replay of the assessment file that worked only in git and only before a fix, and is about a third shorter. A teammate's older copy refuses to rewrite such an open record, naming the release to update to, rather than drop its correction.

### Changed

- **Reading a full audit in parts no longer means quoting part names by hand.** `principles start-audit ID --part index` now prints the command that prints a part once, and each part's name quoted where a shell would split it, as a heading with a space, `#` or an apostrophe needs, so the name runs as printed after that command.

- **A full audit read in parts is answered without guesswork.** `principles start-audit ID --part index` now says, where it hands over the answer to fill, to keep each carried-forward member's entry as printed, filling only any check it asks for. An instruction printed in part now says it is enough for the request's own cases, so an agent need not fetch each whole, which cost one session about 7.7 KB more. It also says that `--as template` prints the same answer at length, with each slot's help, about four times the bytes of `--part response_template`.

- **An audit that raises no findings is no longer refused for leaving them out.** `principles submit-answer` now reads an assessment with no `findings` as one raising none, as it reads `"findings": []`, so an agent that drops the empty list need not answer twice.

- **Acknowledging a changed member takes one command fewer.** `principles list-member-problems --short` now says that the `start-audit ID --member M` it prints is the acknowledgement, for 32 more bytes.

- **Fewer refused steps when reading an audit in parts: a part this audit leaves out reads as empty, not as a wrong name.** `principles start-audit ID --part PART` now answers an optional part, such as `open_findings_elsewhere` or `prior_findings`, that has nothing to list for this request with `part_empty`, 83 bytes, where it refused the name as unknown.

- **Fewer findings wrongly changed or withdrawn: an accepted finding now reads as accepted.** `principles list-open-findings --lines` now prints `accepted` for an accepted finding, where it printed `waits on no one named`, which led one agent to change one finding and withdraw another. The session-start line no longer counts accepted findings among those with no `waits_on`.

- **An audit that raises findings costs less context at its correction step.** `principles submit-answer` no longer prints the correction's answer to fill, which its next step already prints alone with `principles show-open-correction ID` for you to save and fill. For one finding, that is about 1.2 KB less of the 9 KB it printed, and more for each further finding. When a correction answer is refused, the repair points to that command too, not to a template the request no longer prints.

- **A deferred finding left with no write-up is no longer mistaken for a refused one.** `principles show-answer-check` now names each deferral whose `recorded_at` is null, says that null is allowed when there is nowhere to point, and says that `list-open-findings` will then show no write-up for it. The answer guide's deferred example now says null is allowed too.

- **The plugin's Ruby setup no longer costs context in every session.** The `setup-ruby` skill, needed once and only when no supported Ruby runs `principles`, no longer loads its description into each session, about 230 bytes. When no Ruby is found, the session-start message and the `unsupported_ruby` refusal now give your agent the skill's file to read and follow, and it still asks you before installing anything. You can still run `/principles:setup-ruby` yourself.

- **Every session start, clear and compaction now costs about a third less context for open findings.** While audit findings are open, the line `principles report-at-session-start` prints says what to do in fewer words. It keeps whom to raise, not raising one again, and the command that lists whom each waits on. On this repository's 15 open findings, its instructions fell from 382 to 256 bytes at startup and from 385 to 246 after a compaction.

- **Every result costs your agent about a fifth fewer bytes of context.** Each JSON result `principles` prints is now unindented, one field a line, with no space after the colon, so `grep '"status":"question"'` matches every output, refusals included, and `grep`, `sed -n` and diffs read it a line at a time as before. A one-member acknowledgement fell from 6,067 to 4,886 bytes; `list-candidate-files` keeps each file's entry compact on one line.

- **A one-member audit refused during an open full audit now names that audit, not a missing one.** `start-audit ID --member M`, run while a full audit of ID waits on its correction, said the principle had no completed audit; it now says a full audit is open, waiting on its correction, and to submit that correction, with the command that starts the full audit again instead.

- **An acknowledgement across principles costs less context when they map the same member.** `start-audit A B --member M` now prints a shared member's lines once, under the first principle, and the other principle's entry names that principle under `change_shown_under` in their place; when the two judge the member from different text, each still prints its own. On this repository's two layer principles the request fell from about 7.9 KB to about 6.1 KB.

- **An acknowledgement across principles tells your agent which findings it leaves for a full audit.** When `start-audit A B --member M` keeps a deferred finding on a member it acknowledges, its request now names `list-open-findings --lines`, which prints those findings, and each such principle's full audit, the only step that resolves them. Before, the agent had to learn this from `start-audit --help` and read the audit records by script. The request grows by about 290 bytes for one principle, and about 110 more for each further one, run as `principles` with a short project path; a request that keeps no deferred finding is unchanged.

- **Before a full audit writes its record, your agent is told when a carried assessment cites a finding the same audit decided.** `show-answer-check` now lists, under `carried_assessments_citing_decided_findings`, each member whose carried-forward assessment names a finding the answer resolves, withdraws or raises again, and asks the agent to judge it afresh if it no longer holds, before the record is written; `submit-answer` names the same members, and the next full audit to run, for an agent that submitted without checking. Nothing is refused, since a finding id such as F1 can name another record's finding; it used to take a second audit to replace such text.

- **A full audit's answer template is smaller where most members are judged afresh.** `start-audit ID --as template` no longer prints `observation` and `observed_at` in every member's slot, which only a sighting fills; its `left_as_printed_rule` says once that a sighting sets `delivery` to `observed` and adds them. On this repository's largest principle the template fell from about 9.8 KB to 7.6 KB.

- **A full audit of a member edited in two distant places no longer prints the whole file between the edits.** `start-audit`, and `start-audit --member`, now print each edit with a few lines of context, under `changed_regions` when there is more than one, each later one counting the unchanged lines it skipped; a member edited in one place prints `changed_region` as before. On this repository's largest principle, one whole-file member's lines fell from about 9 KB to 1.5 KB, and the whole request from 74 KB to 66 KB. **Breaking:** a script reading only `changed_region` misses a member edited in two places; read `changed_regions` too.

- **Every command a gem install prints is short enough to read and survives a Ruby upgrade.** When the `principles` your agent runs is the gem's own on PATH, each printed command, repair and help page names the bare `principles`, and drops `--project` when run from the project's root, where it named a Ruby and the gem's path, about 100 characters tied to one Ruby release, then the project's absolute path. A run that a bare `principles` would not reach, such as another copy first on PATH, keeps the absolute form.

- **A gem install without the plugin no longer sends your agent to a skill it does not have.** `principles report-at-session-start` ends its changed-member counts by saying to run the commands they print, and `principles report-after-commit` ends at the command it prints, where both named the `/principles` skill, which only the plugin installs; under the plugin they still name it. The session's first line now says whose reminder it is, `Meta-principle: what loads at start costs every session's context; load only what the task needs.`, two bytes shorter than the unattributed line it replaces.

- **A broken or missing `principles` no longer shows you a hook error on every session start and shell call.** Both report commands always exit 0, and every printed hook entry falls back to one line saying `principles` failed to start. The plugin's hooks now run the same commands instead of shell scripts.

- **Filling a full audit's template takes less writing and fewer overwritten instructions.** `start-audit --as template` prints an unchanged check's `check_result` already filled, so only `exit_status` is left to fill; one template in this repository shrank from 7,833 B to 7,663 B.

- **One script can fill an acknowledgement whether it covers one member or several.** A one-member acknowledgement's template and answer now hold `meaning_kept`, `reason` and the rest under `members`, keyed by the member id, as several members' do. **Breaking:** an answer with those fields at the top level, as 0.0.7 printed it, is refused, naming each field and saying it belongs under `members`.

- **A full audit prints its run-and-report instructions once, not once per checked member.** The request and `start-audit --as template` print them once per standing (unchanged, changed or new) with the members they are for, and each member's own entry keeps only its own lines. On this repository's two principles with three and four checks, each print is 425 B and 664 B smaller.

- **Finishing a full audit no longer prints the same command twice.** `next_action` names `commit_with`, the command that commits only the audit's files, where it printed the same command again: 400 B less in the scripted session's result, about 1 KB at a real project's paths.

- **Commands copied from `list-member-problems --short --project ROOT` into a shell elsewhere run on the right project.** Each command it prints now names `--project`, and stderr no longer names the project a fourth time on its own line, keeping only `Details: drop --short.`; without `--project` its output is as before. Nine changed members across three principles print 1,150 B at a 32-byte project path with it, 997 B without.

- **Acknowledging a change no longer leaves the agent waiting for a commit before the members stop being listed.** The acknowledgement's `next_action` now says `list-member-problems --short` no longer lists them, as is true once the record is written, and the commit keeps that record for every other checkout.

- **You can see how long each open finding has waited without reading the full JSON.** `list-open-findings --lines` ends each finding's line with `open N days`, the whole days since it was first raised, as `--short` counts the oldest's; eight findings waiting on the user print 824 B.

- **One script can read the members an acknowledgement names, whether it names one or several.** A one-member acknowledgement's template `basis` and its `submit-answer` result now name the member under `member_ids`, a list of one, as several members' do, where they printed `member_id`. **Breaking:** an answer whose `basis` gives `member_id`, as 0.0.8 printed it, is refused at `/basis/member_id`, saying it is now `basis.member_ids`.

### Fixed

- **`principles report-at-session-start` and `principles report-after-commit` no longer hang when your agent runs them by hand.** Run from a shell that leaves stdin open and sends nothing, each waited as long as the shell allowed, two minutes in one session; each now reads stdin until it closes or a second passes with nothing more, so it adds at most a second to a run. A hook, whose host writes its input and closes stdin, reads it as before.

- **The meta-principle's audit no longer tells your agent its map holds none of the hook, the skill and the passage when it holds some.** `start-audit sticking-to-your-principles` now names, in `package_since_last_audit`'s why, which of the three the map holds: the passage by the heading setup maps it under, the hook as a mapped `.claude/settings.json`, `.claude/settings.local.json` or `.codex/hooks.json` whose hook runs `principles report-at-session-start`, as `show-hook-setup` prints it for a project without the plugin, whether mapped whole or as a passage whose own text runs it, or at the plugin source's own path, and the skill only at the plugin source's own path, since only the plugin installs it. So an agent judging an upgrade no longer raises a finding about a part it has already mapped.

- **On macOS, renaming a mapped file only in case is now caught as drift.** macOS's default disk still opens `Foo.md` under its old name after git renames it to `foo.md`, so `principles list-member-problems` used to report nothing while a clone on a case-sensitive disk could not find the member. It now lists each such member as broken, names the spelling git tracks, and offers a `move-member` to that spelling, ready to run once the agent checks it is the member's file.

- **A full audit no longer loses a kept finding's write-up pointer to a misread template slot.** In `start-audit ID --as template`, a prior finding's `recorded_at` slot read "a write-up pointer or null", and an agent took null for "no new pointer", dropping the one the finding had; it now says null drops it, and left as printed keeps it. `show-answer-check` on the assessment now names each finding whose pointer the answer drops, with the pointer, so your agent confirms the drop before the record is written, where it used to show only once the audit completed.

- **A full audit's correction can be recovered from the retained assessment, with no hand-copied basis.** `show-answer-check ID --file ASSESSMENT --as template` now prints the same correction `submit-answer` printed, and it submits, where a member check answered with a new review line printed another request id and basis that was refused, first as stale and then as edited. Once members are fixed, the stale refusal of that assessment names the members that changed, where it listed every possible cause. Its repair says to answer the open correction, which stays current, where it said to start the audit again.

- **Acknowledging several principles' members in one answer is no longer wrongly refused.** It was refused with `cannot_acknowledge` when a member's check is `list-member-problems --short` and lists another principle's member the same answer acknowledges, because each principle compared the listing with its own members alone; such an answer is now accepted.

- **Acknowledging a member several principles map no longer fails on a `check_result` its template never printed.** `start-audit A B --member M --as template` printed only the first principle's fields, so when only a later principle checked the member its `check_result` was missing; it now prints every field any of them asks for. An acknowledgement that leaves `check_result` out, gives the wrong `command` or gives no `exit_status` is refused with a repair naming the request's own guidance, where one named a full audit's `answer_guide` that no acknowledgement prints.

## [0.0.7] - 2026-11-19

### Added

- **An agent that types `principles help COMMAND` gets the page it wanted instead of an unknown-command refusal.** It prints the page `principles COMMAND --help` prints, and `principles help` the overview.

- **An agent raising the findings waiting on its user at session start reads a line per finding instead of the full list.** `list-open-findings --lines` prints each open finding's principle, id and whom it waits on, where the full list ran 24 KB for 17 findings in this repository; it is refused with `--short`.

- **An agent adding to CLAUDE.md, a rule, a skill's description or a hook's output is reminded, for 112 B, that every such line costs every session's context.** The plugin's session-start hook, in a mapped project, opens with `principles: Every line loaded at session start costs every session's context, so load only what the task needs.`, at startup, clear and compact but not on resume, whose conversation holds it already. `list-member-problems --short --session-start SOURCE` prints it, and the skill line after the per-principle counts, so the hook only relays them.
- **A full audit is no longer refused for an agent clock's own UTC offset.** `observed_at` may carry any offset, such as `2026-11-01T15:00:00+05:30`, and the record keeps the same instant in UTC, `2026-11-01T09:30:00Z`.
- **A full audit no longer asks for the same loading reason again, each audit, for a member whose loading is unchanged.** `loading_decisions` accept `kept`, with no reason, for such a member and the record keeps the last accepted reason; `kept` on a changed row, or one no audit accepted, is refused.
- **Editing a member whose check is `principles list-member-problems --short` no longer needs a full audit.** That check exits 3 while it lists the member, so it could not be acknowledged; now report the 3 and the member ids it lists under `check_result.listed_members`, as the request's `check_instruction` asks. It is accepted when that is what the check lists now and the answer acknowledges every one, so the check is clean once the record is committed; a different list, or a listed member the answer leaves out, is refused.
- **Acknowledging such a member no longer means adding `listed_members` to the template by hand.** `start-audit --as template` prints an empty `check_result.listed_members` slot for it, in a one-member template and in its entry of a template to several, to fill where it is printed; sent back empty beside an exit 3, it is refused.
- **A change that touched several members of one principle takes one answer, not a request per member or a script over their templates.** Give `start-audit ID --member A --member B`, fill each member's entry under the template's `members`, and submit it with `submit-answer --file FILE`: every member's baseline moves in one record write, or the answer is refused whole and none moves. A member given twice is refused.
- **Submitting a filled `--as template` no longer needs its request id typed on the command line.** `submit-answer --file FILE` alone submits it, since `submit-answer` and `show-answer-check` take REQUEST_ID from the answer's own `request_id` when you give none; a REQUEST_ID you give must still match the answer's, and an answer naming none, with none given, is refused.
- **A full audit's template no longer lets an agent miss a check the audit still asks it to run.** `start-audit --as template` names each member whose carried-forward marker the agent might skip at its head, under `carried_checks_to_run`.

- **A release `gem:publish` left `UNCONFIRMED` no longer has to be checked and advanced by hand, as 0.0.5 and 0.0.6 were.** `UNCONFIRMED` now names `bundle exec rake "gem:confirm[RECEIPT]"`, which never uploads and, when the exact versioned download matches the receipt's SHA256, prints `PUBLISHED`, records the receipt and prepares the next local patch.

- **The person publishing can make installing `principles` install the marketplace plugins it depends on, and cannot publish one whose dependency its marketplace lacks, which Claude Code would silently not load.** The plugin publish reads their names from `PRINCIPLES_PLUGIN_DEPENDENCIES` and the build writes them into the manifest's `dependencies`, and the publish refuses a dependency the marketplace does not list. 0.0.7 itself declares none: a practices dependency waits for a later release.

- **A contributor is told by the gate when a ticket README lacks its opening sections.** `bundle exec rake ci` fails when one does not open with Objective, Business value and Done when, each with text, and names what is wrong in each.

### Changed

- **An agent that guesses an option, such as `add-member --heading`, is shown the right one, `--section`, in the refusal itself.** A refused command line's `repair` names its command's usage, such as `Usage: add-member ID PATH [--section HEADING] ...`, before `To see what each takes: principles add-member --help`, where it said only to see `--help`; a missing argument is repaired the same way, as `submit-answer` with no `--file` is, where its repair named every command.

- **An agent at session start is sent to the findings to raise a line each, not to the full list whose JSON it then scripted over.** The session-start line about open findings ends `Whom each waits on: principles list-open-findings --lines`, 657 B in this repository, where it printed 660 B.

- **Each session that starts after members changed spends less context on telling the agent so.** The plugin's session-start hook prints one line per principle whose audited members changed, such as `principles: 3 audited members of clear-intent changed: principles list-member-problems clear-intent --short`, where it printed a row per member, capped at twenty: nine changed members of three principles print 439 B where they printed 730 B. It gets the lines from `list-member-problems --short --session-start SOURCE`, which prints them in place of `--short`'s rows and counts, keeping its stderr and exit status.
- **`list-member-problems --short` names the project once, not on every command, and prints about a third of the bytes.** It names it once on stderr, before its first command, as `In PROJECT (details: drop --short):`, and its commands leave out `--project`, so run them there; the separate `Details:` line is gone, and the acknowledgement lead is shorter. Nine changed members across three principles print 997 B across both streams, where they printed 2,913 B at 463cdb7e, measured in a controller spec with a 54-byte executable path.
- **Acknowledging changed members costs one command per principle, not a lead and a command per member.** `list-member-problems` offers one acknowledgement per principle in `next_action`, in its JSON result and on `--short`'s stderr, `start-audit ID --member A --member B` naming every changed member a one-member audit may judge, after one lead saying when to audit that principle in full instead; it printed 13 command lines for nine members across three principles. A principle with a changed member no acknowledgement may judge still gets its full-audit command.
- **`list-member-problems --short` no longer repeats a commit's subject on every row it changed, nine times for nine members.** Each row is principle, id, newest commit and what it was compared with, then `waiting_on_an_upgrade` where it applies; the JSON result's `history` still gives the subject and earlier commits, and the after-commit hook's rows keep it.
- **Breaking:** a hook or heartbeat reading `list-member-problems --short`'s stdout and exit status no longer misses a member no audit has assessed, which was silent there until edited. It counts, after its rows, each principle's such members, as `ID<TAB>N never assessed`, and exits 3 for them as for a changed member, so exit 4, for edits only to such members, is gone; change any script that tests for 4. The session-start hook still leaves both out. An acknowledgement of a member whose check is `list-member-problems` is refused while that check counts such members, since its commit would not clear them.
- **Filling a full audit's template no longer risks overwriting a paragraph where an integer goes.** Its `check_result` placeholders say only what each field takes, and `exit_status` reads "the check's exit status, an integer", as a one-member audit's does. How to run and report the check, and how to word a review's basis, including your own review, is each checked member's `check_instruction` in the request's context, and `check_instructions` at the head of `start-audit --as template`.
- **Correcting a large full audit takes a template small enough to fill by hand.** The correction no longer hands the agent's own assessments back in its `basis`, about 9 KB: it reads them from the open audit record, and its `correction_template` carries only their digest, `assessment_report_sha256`. A correction whose open record was edited, discarded or restored to the completed one before it is refused, saying to start the audit again.

- **Correcting a full audit in git no longer hands the agent its assessment back.** The correction reads it from an open audit record that an assessment with findings now writes in git, as it already did outside git. Commit only a completed record: `start-audit` says when the record is open and how to discard it, and a one-member audit waits until the correction completes.

### Fixed

- **Two `bundle exec rake ci` gates run at once no longer build the gem over each other.** Each builds its package under a directory of its own in `tmp/`.
- **A served release is no longer checked with a query RubyGems answers 404.** `gem:publish` confirms it, where it checked the versioned download with a cache-bypass query that RubyGems answers 404 even for a served version (checked 2026-11-19 on 0.0.6). That is the likely cause of 0.0.5's and 0.0.6's `UNCONFIRMED`, put down then to slow propagation; the query is gone, and the SHA256 comparison still decides publication.
- **An agent on a loaded machine is no longer left unaware of a commit.** The plugin's after-commit hook reports it when Claude Code starts the hook up to 5 s after the Bash call ended, where it missed one from 2 s late; a commit made up to 6 s before the call began can now be reported a second time, by the next call.

## [0.0.6] - 2026-11-19

### Added

- **A full audit's correction is no longer lost before it is applied.** The submitted correction and its preview tell the agent to save the exact assessment and the correction packet before changing members, since git cannot rebuild the assessment's judgements; in git they also name the read-only `show-answer-check` command, which prints the correction again while the request's inputs are unchanged.

- **Merging or splitting principles no longer orphans an audited map's record.** `remove-principle ID` removes only the map, keeping its member files and audit history, and refuses without `--confirm` when the map has a current audit record, which it then keeps with its open findings.

- **A carrier that loads only under some paths is less likely to be mapped and then copied into a parallel version.** When an added member brings a Claude Code loading scope new to the map, `add-member` asks whether each carrier will be available where the principle applies, or should link to another. The scope is predicted from the paths, not observed delivery.

- **A rule that may be split across adjacent sections mapped under different principles, which no audit compares, is now flagged.** When an added member's Markdown section sits next to one mapped under another principle in the same file, and neither map has a completed full audit, `add-member` names both locations and asks whether they carry one rule or distinct principles.

- **A new map is no longer committed without asking whether it is complete.** For a map of one or two members with no completed full audit, `add-member`'s question also asks whether every carrier of the same rule is mapped and whether any member belongs to another principle, once per sitting.

- **Contributors wait about 2.3 times less for the unit checks.** `bundle exec rake spec:unit_parallel` runs them in three isolated groups at once, with complete failure reports, in about 7.6 s against about 17.4 s for `spec:unit`, in two samples.

- **Finding the carriers a survey left out no longer takes greps and header reads.** `show-candidate-outlines PATH...` prints the outlines of only the files it names, within the survey's output budget: in one case the survey had left 130 of 133 candidates at path and size, with both missed carriers among them.

- **A later session no longer repeats `--also` or rediscovers where its project keeps guidance outside the places hosts load.** `list-candidate-files` now includes the project's recorded guidance search paths with their match counts, and refuses a configuration it cannot use rather than silently dropping it.

- **Where a project keeps guidance outside the places hosts load, such as docs and runbooks, can be recorded once for later surveys.** `add-guidance-search-path GLOB` and `remove-guidance-search-path GLOB` write only the project's versioned `.principles/guidance-search-paths.json`, and an invalid, linked or newer configuration is refused and kept as it is.

- **A survey can now cover guidance kept outside the places hosts load, such as docs and runbooks.** `list-candidate-files --also 'GLOB'`, repeated for each location, outlines selected skill references, names other text files by path and size, and reports each glob's match count, zero included; it does not save the location, and ignored files stay unread.

- **A survey for extracting the principles a change landed no longer leaves out the change's own documents.** `list-candidate-files --commits-after REV` (REV a sha, branch or `HEAD~3`; needs git) lists first the files changed after REV, each marked `changed_in_range`, with any Markdown they changed outside the places hosts load. Past the output budget the range's outlines are cut only after every other file's are left out, and when they alone pass it the survey asks for a later REV rather than choosing which to drop.

### Changed

- **An answer recorded against a principle that was removed and recreated under the same id is no longer accepted.** An assessment or correction is refused when a commit since its base left the map's id absent, even when the map was recreated identically; unrelated commits are still allowed, and first-parent history git cannot give or verify is refused before any record is written.

- **Breaking:** recreating a removed principle's id now needs the removal committed first. `create-principle`, or the first `add-member` that creates the map, refuses while the map is still at committed HEAD and when git history is unavailable; once the removal is committed, the recreated map takes up its retained audit record as before.

- **A survey of a project that already has maps is less likely to lose how to continue under a long file inventory.** `list-candidate-files` now prints the survey's instructions, the existing maps' descriptions and the commands to choose from before the inventory.

- **Extracting principles in a project that already has maps no longer skips the survey.** `list-principles` now offers a general survey and one scoped to a change, and `create-principle`'s help and the Principles skill send the agent to survey, compare with the existing maps and audit new ones, where `list-principles` offered only `show-principle` and `start-audit`.

- **A candidate rule is less likely to be split into a new map when it belongs to an existing principle.** The survey gives each current map's id and description under `mapped_principles`, asks the agent to compare its candidate rules with them, and offers `add-member` for an existing principle beside `create-principle`; the table still comes before the questions.

- **Acknowledging one member takes a 260 B answer instead of filling a long form.** A one-member audit's template, in its request and under `start-audit --member --as template`, now prints only the fields the agent writes, and its question names what an answer may add (quotes, `basis.base_commit`, the check's `command` and `review_basis`), each read as the request printed it when left out. The check's run-and-report instructions moved to the request's `context.check_instruction`.

- **A checked member's acknowledgement has one integer to fill, not about 330 characters of prose to overwrite.** A one-member audit's template prints `check_result.exit_status` as "the check's exit status, an integer", and how to run the check and report it moved to `context.check_instruction`.

- **Acknowledging one member no longer means copying `base_commit` and the quotes back.** The answer may give only `request_id`, `basis.member_id`, `meaning_kept` and `reason`, and a checked member's `check_result` only its `exit_status`; what is left out reads as the request printed it, a quote given is still checked, and an answer to a request whose member changed since is still refused as `stale_request`.

### Fixed

- **A commit made in another checkout from one Bash call no longer goes unreported.** The plugin's after-commit hook now checks each directory the command `cd`s into or names with `git -C`, after the call's own, as in `cd CLONE && git commit`, and tells the agent which mapped members the commit changed. A target in one layer of single or double quotes is read without them; one holding a variable, a backtick or a backslash is not read, and when one call moves two mapped repositories only the first is reported.

- **A release can be confirmed later when RubyGems does not yet serve its upload.** `gem:publish` checks the exact versioned download up to 61 times, pausing 5 s after each 404, and when it still cannot confirm, or completion fails, it keeps the unconfirmed evidence and any newer local work for a later exact confirmation.

- **Copying an example into an audit answer no longer brings instructions with it or gets a sighting date refused.** The examples are kept apart from the prose that explains them, name where each goes and its alternatives, and use `null` for a current sighting.

- **An added or moved passage member no longer ends silently at the first match of an ending text that occurs more than once after its opening.** `add-member` and `move-member` refuse that ending before writing, saying how many matches overlap and where; existing maps and their evidence are read as before.

- **A correction that fixes a finding by removing obsolete members from the map can now be completed.** A fixed disposition may declare the exact members removed, and the correction completes, keeping their source files and the earlier findings and their ages.

- **A refusal over unverifiable first-parent history now names the right commit.** It named the current HEAD even when the history checked ended at an earlier one.

- **Commit ancestry can now be verified in a repository whose history holds a commit with unrelated author metadata that is not valid UTF-8**.

- Contributor-facing: a verified git snapshot stays fixed when a caller keeps its captured revision, so changing the SHA it exposes cannot point its guarded entry reads at another commit.

- **`remove-principle`'s help now says what removal does:** it deletes the map, which needs committing only if the map was tracked, and keeps the audit and member files.

- **New maps are no longer invisible to `list-member-problems --short`, which named never-audited older maps but not new ones.** Each map with no completed full audit is listed before the baseline guidance, an empty one asking for a member and the rest told to commit, then audit; exit statuses for changed members are as before.

- **A prepared assessment answer blocked by an uncommitted edit elsewhere in a file its members share is no longer lost.** The refusal says to commit the intended changes, then submit the same answer unchanged; a new audit still needs its files committed, and a stale answer is repaired as before.

- **A survey with `--commits-after` no longer leaves out what the change touched in mapped enforcement files and in Markdown references inside skills,** which it left out or counted only by directory. Unmapped application code stays outside the range's additional selection.

- **A survey's statement of what it covers is now complete.** It names the places hosts load by convention, the Markdown a commit range changed and the locations chosen explicitly, where it claimed only the conventional host files were listed.

- **Project text that happens to match the survey's internal JSON placeholder is now shown as written,** including a map's description printed before the file inventory.

- **A survey of a small change no longer wrongly reports its range's outlines as over budget.** They are reported over budget only when their own measured bytes exceed it, not because of a large unchanged entry file or list of uncommitted files.

- **Sending a checked member's `check_result.exit_status` back as its one-member template printed it is now told the field is still to write, beside `meaning_kept` and `reason`,** where it was refused as text with a repair offering a `not_run_reason` that template refuses.

- **A commit made at the very start of a Bash call is no longer missed by the plugin's after-commit hook.** The hook reads the clock a moment after the call ends, and the clock and the reflog's time count whole seconds, so it now counts a move from a second before the call's start; in exchange, a quick call made up to about two seconds after a commit can name its changed members again.

- **`list-member-problems`' `next_action` no longer reads as sending a checked member past the one-member audit offered just above.** It says a member needs a full audit when its check is new, changed or does not pass, where it said any member with a check did.

- **A passage member whose ending text is no longer in its file now gets a repair that can succeed.** `repair_with` names a `move-member` with `--ending-at NEW_ENDING_TEXT` to fill in, where it repeated the lost text, so the printed move failed the same way; the opening text is kept.

- **Session start and `list-member-problems` no longer slow down with each member a map gains.** They read the map and the members' file at the same commits once for every member, and now ask git once a command for each, and every member is read at the commit HEAD named when the command began, where a commit landing mid-command could leave some read at one commit and the rest at the next. The session-start hook's spec of a 21-member map fell from 3.6 s to 1.4 s.

## [0.0.5] - 2026-11-16

### Added

- **An agent reading a full audit's request can read any instruction it prints in part whole.** `start-audit ID --instruction FIELD`, such as `prior_findings_instruction`, prints every paragraph of a field the request trims, and the request names each trimmed field with that flag under `trimmed_instructions`.
- **A one-member audit's template can no longer acknowledge a change unfilled, and takes no script to get.** `start-audit ID --member MEMBER --as template` prints the answer alone, to fill with `meaning_kept` and `reason` and submit, and a template sent back as printed is refused, where `meaning_kept` printed `true` and so acknowledged the change without a judgement.
- **Quoting a one-member audit's change takes no hunt for the changed line.** The request prints `first_changed_lines`, the first line on each side of the change that the other side lacks, and on a line over 200 characters only the changed span with 30 characters either side.
- **Editing a checked member no longer forces a full audit when the check is the one the last full audit ran.** `start-audit ID --member MEMBER` acknowledges the edit with one passing run of that check, and `list-member-problems` offers it for such a member; a check new, changed, removed or reported not run since that audit still needs a full audit.

### Changed

- **Surveying a project's files takes no heading-grep script, which one agent wrote over 45 files.** `list-candidate-files` prints each listed Markdown file's `outline`: its headings in order, each one's top-level list items, a file's whole frontmatter `description`, and an `opening_line` of up to 160 characters, leaving out a file possibly test data. The survey question then asks the agent to name, under the table, the files that look ticket-local or boilerplate, with why.
- **A project survey spends less context on pretty-printing, which cost 17% of a 66 KB result on a project of 45 files.** `list-candidate-files` prints each listed file's entry compact on a line of its own and the rest pretty.
- **A project survey arrives in the conversation, where a project of 45 files' 41 KB had arrived as a saved file the agent scripted over.** `list-candidate-files` stays within 28,000 B, under Claude Code's inline limit for a tool result, by shortening outlines one step at a time across every file, keeping the root `CLAUDE.md` and `AGENTS.md` outlines whole, and naming under `inventory` each file whose outline it cut or left out.
- **A survey's opening lines are cut mid-clause less often: 30 of 45 had been.** `list-candidate-files` ends each `opening_line` at its last sentence end within 160 characters, or else on a word with "…".
- **A new project is surveyed, with the user shown one table, before any question is asked, rather than being asked to pick a principle first.** `list-candidate-files` has the agent read each listed file's headings and opening lines and show the principles they carry, and only then asks which to map, with the owner's questions about test data, ignored and untracked files.
- **Setting principles up is offered only after a first map and audit have shown their value.** A completed full audit's `next_action` ends by offering `show-meta-principle-passage` while principles is not set up.
- **A new project's first screens lead with mapping, not with setting principles up.** `list-candidate-files` and `list-principles` no longer lead with the "Set principles up first" line, `list-principles` with nothing mapped names `list-candidate-files`, and a completed audit offers setting up instead.
- **Breaking:** type `/principles` to start the plugin's skill, where it was `map-and-audit`, and expect it shorter. Its text is now a short mental model and its first command, `principles list-principles`, leaving the steps to what each command prints, and "What stays yours" is kept whole.
- **Changed members shown at session start or after a commit now send the agent to the `/principles` skill as where to start with them, where those reports had said the skill says how to audit them**.
- **A user whose PATH holds an older `principles` ahead of the plugin's now learns that a copy ran in place of the plugin's, where nothing said so.** The plugin's session-start hook says it in one line naming both versions and that copy's path, and stays silent when they match, when PATH has no other `principles`, or when the other prints no version.
- **The meta-principle passage is now asked to be placed as printed, after two sentences of an agent's own were added on a fresh install.** `show-meta-principle-passage`'s question asks the agent to place the passage exactly, adding nothing, and to say anything else, such as where only a reader enforces a step or how a teammate gets `principles`, in a sentence of its own after it.
- **Acknowledging a small change asks for under 4 KB of the member's file instead of reading it twice, about 19 KB for a one-line change to a short file of long lines.** A one-member audit's request now asks for it in under 4 KB, printing `member_lines` whole only within about 1.3 KB and otherwise the changed region with a line or more of context, and leaving out a side too long to print with `read_instead` to read it; the full audit's `acknowledged_since_last_audit` prints the same way.
- **A full audit's request leaves out the instruction paragraphs for cases that do not hold, so an agent reads only the guidance that applies.** Each prints only when its case holds, such as the definition of observed when a member is judged afresh, and `start-audit ID --instruction FIELD` prints any one whole; carried assessments stay carried.
- **A full audit's request spends less context on members nothing has flagged: 45 KB instead of 51 KB for 2 judged members and 9 carried.** The request prints each carried member no flag fires on as its `id`, `role`, any check and a few `carried_forward` fields, and one whose evidence or file changed, or on whose lines a finding is open, whole; `show-audit ID` shows each stored assessment.
- **An agent submitting an answer is no longer led to pass a principle id where the request id goes.** `submit-answer` and `show-answer-check` name it `REQUEST_ID` in usage, help and refusals, where `ID` and `REQUEST` misled, and a missing argument is refused once for all that are missing.
- **A mistyped field in an answer or record now draws a refusal that names the fields this tool reads in that place.** The refusal names the fields this tool reads in that place, such as `it reads command, exit_status and review_basis`.
- **A resumed session repeats less of the open findings its conversation already holds, where about 650 B were repeated.** The plugin's session-start hook prints at a resume a short line with the count, the oldest's age and name, and the `list-open-findings --short` command for the whole; `--session-start` takes `resume`.

### Fixed

- **An audit answer is repaired in one pass, not one refusal per problem.** An answer holding a field left as its template printed it, its own template's or another's, is now refused naming every other field its shape refuses too, such as `meaning_kept` given as `"true"`, and the message says it lists both.
- **Another template's placeholder text is no longer recorded as an agent's own words.** Any text some other template of this release prints is refused as that template's placeholder, whatever its ending, such as an acknowledgement whose `reason` was a correction's "Why, and what remains", which was accepted and recorded; an older template's lower-case `raised_in` placeholder is refused in the same one refusal.
- **Acknowledging a change to a checked member no longer loops on a repair.** The one-member audit template, filled as printed, is now accepted, where its `check_result` placeholders were refused as another template's.
- **A refusal message no longer repeats the answer file's absolute path.** Every refusal message that names the answer's file names the answer instead, the path stays in the refusal's `path`, and a missing `--file` says "The answer file does not exist".
- **A change can no longer be acknowledged by quoting a line it left alone.** A one-member audit's answer whose `old_line` or `new_line` both sides of the change hold is refused with a repair naming `first_changed_lines`, where a line a pure insertion left alone passed; "" is accepted for a side with no changed line.
- **A passage member whose opening text is gone from its file can now be repaired from the printed command.** The `move-member` that `repair_with` prints names `--starting-at NEW_OPENING_TEXT` to fill in, where it repeated the lost text and failed the same way, and a passage located by its opening text alone is repaired without `--section HEADING`.
- **Committing a completed audit as printed no longer leaves its changed map uncommitted** when the correction declared `moved_members`: `files_to_commit` and `commit_with` now name the map. The repair and the correction guide say that a move which kept the member's id is declared `{"from": ID, "to": ID}`.
- **A finding's opening and a long wait in the session-start line no longer end mid-word or at "(e.g.".** `write_up_opening` is cut at the first sentence end outside any parenthesis, and both are cut after the last whole word.
- **An agent whose commits changed only members waiting on an upgrade still learns how many other changed members are listed.** The after-commit hook's context gives the count and the command that shows each, as it does after other commits.
- **A full audit's guidance no longer leads an agent to write what the tool then refuses.** `answer_guide` shows a member check's `check_result` flat, as an answer gives it, `observed_at`'s placeholder for a dated record asks for 00:00:00Z, a prior finding's `action` placeholder is printed as a change, a decision that gives the action its finding already has is refused with a repair naming both ways on, and `ambiguous_passage` names the line of its first five matches and how many more.
- **A `check_result` given for a member with no check is refused with a repair that removes it, where the agent had been asked for a missing `command`.** The repair names each member that holds the principle's check.

## [0.0.4] - 2026-11-13

### Changed
- **A project's audit records survive upgrades between releases without silently losing fields.** From this release every record is written with its `format` and `format_first_release`, the release that first wrote that format, ahead of its other fields, so a later copy can refuse to rewrite a record it would lose fields from, as 0.0.1 dropped a finding's `reason` from a 0.0.2 record; a record without them reads as older than format 1.
- **Giving a new review line for a check no longer means adding a field by hand.** `start-audit --as template` prints `review_basis` for a check the last audit ran too: left as printed it keeps that audit's line and date, replaced it records a new one.
- **Raising a finding in a full audit no longer depends on a guide the template does not print.** `start-audit --as template` prints one finding to fill in `findings`, each field saying what it takes and its `proposed_action` that fixing, deferring or accepting it is the correction's; left as printed it raises none, and a finding otherwise filled is refused while a text field is left as printed.
- **Filling `start-audit --as template` takes one rule, stated once, instead of one per placeholder.** `start-audit`'s first step now says that a field the answer leaves as printed is read as omitted, where each placeholder said so in its own words.
- **A full audit's prior-findings template is about 40% smaller for three findings** (6,489 to 3,903 B; each decision 1,705 to 843 B). Each placeholder in `start-audit --as template` now says only which decision takes it and what, and "else kept" where leaving it keeps the finding's. An answer that leaves a 0.0.3 template's placeholders in place is not read as leaving them.
- **Giving a prior finding's evidence no longer means guessing its shape.** `start-audit --as template` prints each prior finding's `evidence` and `problem_evidence` as one pointer to fill, `problem_evidence`'s with `replaces` as a key, where each printed as a line of text; `start-audit`'s first step says once that a field saying "else kept" keeps what it had when left as printed, and null drops it.
- **A filled answer no longer needs `start-audit`'s help to know how a field left as printed is read.** Only that help, which the agent filling the template does not read, said it; the template now states it once, in `left_as_printed_rule`, which the answer may send back and which is never recorded. Each prior finding's decision field now says what to do when its decision does not take it, `replaces` left as printed is refused as such, and `start-audit`'s first step asks for your own judgement rather than filling by hand.
- **Mapping several members in one sitting uses about 700 bytes less of context for each member after the first.** `add-member` prints its reminders, to commit the map, how to show it and the next step, only with a principle's first member or, in git once it has a commit, while the map file is as last committed; its help says so.
- **Filling a correction from `submit-answer` no longer means guessing what each `action` may be.** `submit-answer` and `show-answer-check` print one correction template, each `action` its placeholder naming the four actions and what each adds, where `submit-answer` printed it null.

### Fixed

- **`rake gem:publish` now refuses to upload a gem holding a harness component.** The gem is packaged from an allowlist, its executable, Ruby, data and schemas and the prompts it prints, and `rake gem:publish` refuses, before any upload, a built gem holding a harness component such as a `CLAUDE.md`, a skill or a hook script, naming each; this is a packaging guard, since the gem carries the CLI alone.
- **An audit can no longer be completed with another template's placeholders recorded as a finding's problem and whom it waits on.** An assessment or correction answer holding another template's placeholder in any field, free text included, is refused in one `invalid_answer` naming every field, where such an answer, repaired field by field, completed the audit; text is read as a placeholder by its ending, so reword the ending of text that is your own.
- **Readers of the plugin's copy of `CHANGELOG.md` can follow each commit and ticket it names.** Each now links to this repository on GitHub, where its links relative to this repository resolved nowhere inside the marketplace's plugin folder.
- **An answer that names another request is refused up front, instead of being repaired field by field.** Every phase of `submit-answer` and `show-answer-check` refuses it as `request_mismatch`, and one for a record a later copy wrote as `newer_audit_record`, before the rest of its shape.
- **An answer filled from another template now says to start from this request's `response_template`,** where the refusal printed the field's pattern: a `raised_in` that is neither a full sha nor this template's placeholder, as such an answer leaves it, is refused as not this template's placeholder.
- **An assessment answer whose request no longer matches the project now says so first.** `submit-answer` and `show-answer-check` refuse it as `stale_request` before the rest of its shape is read, where a field the template said to leave as printed was refused first with this release's placeholder pattern (an older template's answer to a request that still matches is still refused so); `stale_request` names another release or checkout of principles among its causes.
- **Whether `list-member-problems --short` exit 0 means all clear is now stated, not inferred.** Its help and the `principles:map-and-audit` skill state that `--short` exits 0 while every change waits on an upgrade, since no audit can act on one until then, where only the help's "only waiting rows" implied it.
- **A principle whose audit record a later copy wrote is now told apart in `list-principles`,** where its row looked like any other, or was a bare refusal: it shows `record_waiting_on_an_upgrade` beside it, its `format` and `format_first_release`, with its members counted against the hashes that record holds even where this copy cannot read the rest of it. `next_action` names those principles, says once how to update and offers `start-audit` only while another is left to audit, where it offered one `start-audit` refuses.
- **A commit that changed a member whose audit waits on an upgrade no longer sends the agent to audit it.** The after-commit hook's context names that member apart from those to audit, with the line saying why and how to update.
- **Mapping several members in one sitting no longer repeats how a fix claims the new member while a correction may be open.** `add-member` prints it only with the other once-per-sitting reminders, on the first add-member since the map was last committed, where each member mapped in one sitting repeated it.
- **One unreadable audit record no longer hides every other principle's open findings.** `list-open-findings` and its `--short` line list the open findings of every principle this copy can read, leave out a record a later copy wrote that it cannot, name it under `records_waiting_on_an_upgrade`, and refuse it only when its principle is named, where it refused for that one record and the session-start hook said the command failed.
- **`show-audit` of an audit record a later copy wrote now says why it cannot act on it.** It shows `record_waiting_on_an_upgrade`, saying its audits and acknowledgements wait on an upgrade and how to update, where only `start-audit`'s refusal said so.
- **A record a later copy wrote no longer blocks the check of every member, or leads to audits this copy would refuse.** `list-member-problems` and its `--short` stderr name each such principle under `records_waiting_on_an_upgrade`, saying its audits and acknowledgements wait on an upgrade and how to update, and compare its members read-only with the hashes that record holds, even where this copy cannot read the rest of it; each changed one is marked `waiting_on_an_upgrade`, in `--short` in a sixth field, with no audit offered, so an edit to one still shows. `--short` exits as the other principles leave it and does not say no principle is mapped, and the session-start hook prints the line, where it offered audits this copy would refuse, or refused the whole check when this copy could not read the record.
- **A later copy's audit record is no longer rewritten by this release, dropping fields it does not know.** `start-audit`, with `--member` and `--write-ups` too, and again `show-answer-check` and `submit-answer`, each reading the record afresh, refuse a record at a newer format as `newer_audit_record`, naming the release that first wrote it and saying to leave the record as it is.
- **A newer audit record is no longer reported as broken.** Every command that reads one this copy's schema cannot read refuses it as `newer_audit_record`, where it was refused as `invalid_audit_record` with a repair to fix or restore a record that is not broken.
- **One refusal, instead of one at a time, now names every judgement left as `--as template` printed it.** It names an observed member's `observation` and a `recent_decision` with both forms left as printed, beside the assessments, where each took its own refusal in turn.
- **The same refusal now names each prior finding whose `decision` is left as printed,** where a second submit refused it as `invalid_decision`.
- **An answer whose keys are reordered, as `jq -S` does, is accepted.** The request id digested its basis in printed key order and refused it as `stale_request`; request ids printed by 0.0.3 no longer match, so start an audit again after upgrading.
- **A correction answer whose `basis` was edited is refused for what it is.** It is refused as `invalid_answer` at `/basis`, where it was refused as `stale_request`, which said the project had changed and to start again.

## [0.0.3] - 2026-11-12

### Added

- **A release's dated history is cut with one command.** The person publishing runs `rake changelog:cut`, which moves the curated Unreleased entries under `## [RELEASE] - <today>` and refuses an empty Unreleased or a version already cut, so the gem and the plugin publish from one dated history.

### Changed

- **A gem release can no longer go out without its dated changelog section, and the plugin shares that one history.** Root `CHANGELOG.md` is now the plugin's changelog too (the plugin build copies it, `plugin/CHANGELOG.md` is gone, and a plugin publish needs the version's dated section), and `gem:publish` refuses a candidate whose section is missing or not dated today, and no longer edits a changelog after upload.
- **Reporting an observed delivery in a full audit takes fewer edits.** `start-audit --as template` prints `observation` and `observed_at` beside each fresh member's `delivery`, so an agent fills placeholders instead of adding fields.
- **A plugin user can see how to install it.** The plugin's README now gives the install line, the `/plugin install` command, which Claude Code's plugin validation asks for.

### Fixed

- **An agent that adds a member as a correction's fix is told how to record it, not only offered a fresh audit.** `add-member`'s result says that, in git once a commit holds the map with the member, the member is named in the fixed disposition's `changed_members` and the correction submitted.
- **Fewer wrong turns filling a new or changed check's `exit_status`.** Its placeholder now says the commit that set or changed the check and that `show-audit` prints the command the last audit ran, where it pointed at `context.members`, which `start-audit --as template` does not print.
- **A placeholder can no longer be stored as an audit's judgement.** A full audit answer that sends back a member's `assessment` or the `collective_assessment` as the template printed it is refused, naming every such field in one refusal; a correction already refused its own.

## [0.0.2] - 2026-11-12

### Added

- **A Claude Code user can install `principles` and see what changed in the guidance the agent reads, without running a command.** The `principles` plugin, first written to its plugin marketplace as this release, carries the CLI with its `map-and-audit` and `setup-ruby` skills and a SessionStart hook that puts changed mapped members into context at startup, resume, clear and compaction; a hook after each Bash call does the same when the call committed, amended or merged, and is silent otherwise.
- **Publishing the gem checks it before the next patch version is prepared.** The person publishing runs `rake gem:publish`, which keeps the built artifacts and confirms their checksums before preparing the next patch version.
- **Contributors are asked to keep the changelog current as changes land.** A mapped practice for maintaining the changelog now sits among the project's principles, held like the others.
- **An agent can fill a full audit's answer without writing its shape from memory.** `start-audit ID --as template` prints the answer alone, to save under `$TMPDIR` and fill, each placeholder saying what its field takes, including the allowed values of each prior-finding and loading decision.
- **An agent whose full audit found problems gets the correction's answer ready to fill.** `show-answer-check` prints `correction_template` for an assessment with findings, with its request id and basis digests filled in and each action naming the four to choose from, so only its dispositions are left to fill before submitting it after the assessment.

### Changed

- **Reporting a check's result in a full audit takes one placeholder replaced, not a field added.** `start-audit`'s template starts a checked member's `check_result` with `exit_status`, whose placeholder says how to run and report the check, beside `not_run_reason`; a field left as printed counts as not given, a check no audit ran gives `review_basis` to fill too, and an unfilled `exit_status` or `review_basis` is refused by name.
- **An agent answers a prior finding by replacing placeholders alone.** `start-audit --as template` prints each field a prior finding's decision may give with its own placeholder saying which decisions take it, including everything `still_holds` may give; a field left as printed counts as not given, so leaving `waits_on` as printed keeps the ask. `recent_decision` prints both its forms the same way, and each `loading_decisions` entry prints a `reason` to fill.
- **A finding whose term was renamed can have its problem restated.** A `still_holds` decision can restate the problem of a prior finding whose record states one, when a term in it was renamed or a fact it names moved; the finding keeps its id and `first_raised_at`, and the completed result names each restated problem, as it was and is now, under `prior_findings_problems_restated`.
- **An agent told of changed mapped members is pointed to the skill that says how to audit them.** The session-start and after-commit hooks' reports name the plugin's `map-and-audit` skill; quiet output is unchanged.
- **The plugin's skill is loaded when principles come up, with a shorter always-loaded description.** The `map-and-audit` skill's description asks the agent to load it when the user mentions principles, wants a rule to always hold, asks why guidance drifts, or a mapped file is about to change, and the description loaded in every session is shorter.
- Contributors: loading aggregates are attributed to their documented host assumptions, without reopening existing audit evidence.
- Contributors: bounded UTF-8 member reading now lives in one data owner, with local-member behaviour unchanged.

### Fixed

- **A correction that defers, accepts or disagrees no longer needs fields only a fix uses.** Such a disposition may omit `changed_members`, `evidence` and `reassessment`, which was refused as `/dispositions/0/changed_members is required`; a `fixed` disposition missing one is still refused, naming it, and a reassessment or evidence on any other action is refused rather than dropped. The correction template's `action` and `reassessment` placeholders now say so.
- **A finding's reason for deferring, accepting or disagreeing is no longer lost.** The `reason` a correction gave is kept in the audit record and printed in `list-open-findings`, and the next full audit keeps it with the finding, or takes the new reason a `still_holds` decision gives with a new action; a fix keeps its reassessment instead. An older copy of `principles` that rewrites the record drops the field, until that is fixed.
- **A reason that would have been silently dropped is now refused.** A `still_holds` decision that gives a `reason` but changes no `action` is refused, saying to restate the finding with `problem`.
- **`start-audit`'s help no longer misleads about whose evidence a prior finding carries.** It now says a prior finding's evidence is the listed finding's, and that only a `resolved` decision may give evidence of its own.
- **`principles` run from a nested directory finds the project's store.** It reuses the nearest project store while keeping explicit independent projects and Git worktree boundaries apart.
- **A project that has mapped its meta-principle is still pointed at its first own principle.** The setup cue to map a first own principle survives the meta-principle's mapping.
- **A team enabling the plugin in a committed setting learns what teammates need.** Setup and help now say marketplace access is required for the committed plugin enablement setting to help teammates.
- **A short check's exit statuses are described correctly in help.** Help now distinguishes the exit status for a change that was assessed from one never assessed.
- **An agent finishing an audit is prompted to review the project's own rules before committing, and `submit-answer`'s help says accurately what it writes.** The help states the boundary between audit-record writes and member guidance, where it falsely claimed it wrote no project files, and the commit recipes now come after a prompt to review each diff and follow the project's verification and commit-message rules.

## [0.0.1] - 2026-11-10

_Initial RubyGems release._

### Added

- **A project can map each principle to every place that carries it.** Members are mapped by file, Markdown section or passage, and supported structured selectors.
- **A project can tell when the guidance carrying a principle has drifted.** Mapped members are audited, findings retained and changes acknowledged, with agent judgement kept apart from deterministic validation.
- **Installing needs only Ruby.** The standalone `principles` command runs on Ruby 3.4.2 through 3.4.x with no runtime gem dependencies.

[0.0.1]: https://rubygems.org/gems/principles/versions/0.0.1
