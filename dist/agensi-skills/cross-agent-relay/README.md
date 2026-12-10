# Cross-Agent Relay

**Hand each task to the AI agent that is best at it, and have important answers cross-checked by a second agent until they agree, all from your current coding agent with plain shell calls.**

## The Problem It Solves

Every agent has blind spots. One cannot open a certain site or video, another only searches a cached index, a third shares the same habits as the model that wrote the code you want reviewed. If you only ever use one agent, you inherit all of its gaps. This skill lets your current agent:

- **Route by capability.** A registry (`.harness/agents.yaml`) lists what each installed agent is good at, with the source of each claim (`docs`, `user_observed`, `untested`). The skill proposes the best fit; an agent you name always wins.
- **Delegate read-only.** Other agents research, read, and review through their non-interactive modes with read-only flags. Only your current agent edits files, and a comparison of the repository before and after every call shows files the other agent added, changed, or deleted, and changes inside the Git folder such as hooks or commits (see Safety Notes for what it cannot see).
- **Cross-check what matters.** For research conclusions, design decisions, and review verdicts, a second agent (preferably another vendor) checks the answer claim by claim. They exchange rebuttals for up to 3 rounds; if they still disagree, you decide.
- **Stay in control.** You approve every call (one approval covers a whole cross-check plan), every prompt is checked for common secret formats, and every exchange is recorded.
- **Manual relay for interactive-only abilities.** Some abilities exist only in another agent's interactive session (agy reading a page or video with its browser, for example). The skill prepares the prompt, you run it there and paste the answer back, and it is recorded and cross-checked like any other call. With `shared-terminal` installed, the agent can instead run that session in a visible pane (a pane relay) while you watch and answer its approval prompts.
- **Not just code.** Web research, reading pages and talks, design reviews, and code reviews all work the same way.

Registry entries ship for Claude Code, Codex CLI, agy (Google Antigravity CLI), Gemini CLI, GitHub Copilot CLI, and Grok Build (formerly Cursor CLI).

## Requirements

- A coding agent that can run shell commands in a Git repository (Claude Code, Codex CLI, GitHub Copilot, Cursor/Grok Build, or similar).
- At least one other agent CLI installed and signed in. Calls use that agent's own subscription or API quota.
- Prompts go to the other agent's vendor, and so does the content of any file that agent opens while it answers (it can read the repository) and, for Codex CLI, the output of read-only commands it runs. Check that this is allowed for your code and data.
- The `timeout` command from GNU coreutils. On macOS, install coreutils and use `gtimeout`, or leave it out and watch the call.
- Not designed for chat-only apps.

## What's Inside

```text
cross-agent-relay/
├── SKILL.md                        # delegation, cross-check, and cross-vendor review procedures
├── agents.example.yaml             # capability registry for 6 agent CLIs (copy to .harness/agents.yaml)
├── templates/exchange-template.md  # record of one delegated call
├── templates/crosscheck-template.md # record of one cross-check
├── README.md
└── LICENSE
```

## Install

Copy the `cross-agent-relay` folder into your agent's skills directory.

| Agent | Project-level location | Personal location |
|---|---|---|
| Claude Code | `.claude/skills/cross-agent-relay/` | `~/.claude/skills/cross-agent-relay/` |
| Cursor desktop app (now Grok Build) | `.cursor/skills/cross-agent-relay/` | `~/.cursor/skills/cross-agent-relay/` |
| Grok Build terminal (formerly Cursor CLI) | `.grok/skills/cross-agent-relay/` | `~/.grok/skills/cross-agent-relay/` or `~/.agents/skills/cross-agent-relay/` |
| GitHub Copilot | `.github/skills/cross-agent-relay/` (also reads `.agents/skills/` and `.claude/skills/`) | `~/.copilot/skills/cross-agent-relay/` or `~/.agents/skills/cross-agent-relay/` |
| Codex CLI and other agents | `.agents/skills/cross-agent-relay/` | `~/.agents/skills/cross-agent-relay/` |

Run these from your project root. They assume the `cross-agent-relay` folder is in the current directory, which is what the skill's ZIP unpacks to. From a clone or the full pack, put its path in front, for example `cp -r ~/agent-workflow-skills/cross-agent-relay .claude/skills/`.

```bash
# Claude Code, project-level
mkdir -p .claude/skills
cp -r cross-agent-relay .claude/skills/

# Set up the registry, then edit it: enable the agents you have, check flags for your versions
mkdir -p .harness
cp .claude/skills/cross-agent-relay/agents.example.yaml .harness/agents.yaml   # plugin install: ask "Set up cross-agent-relay in this project" instead

# Optional: keep exchange records (they contain prompts) out of Git
echo ".harness/exchanges/" >> .gitignore
```

### Optional: agy's Browser for Manual Relays

agy reads pages and videos only in an interactive session with `/browser`, which drives a running Chrome through remote debugging. Check the mode line and switch to plan mode (Shift+Tab) before sending anything: started without `--mode plan`, agy 1.5.27 opens in auto mode, which approves edits, and `/browser` works in plan mode.

1. Start Chrome with a separate profile that has no sign-ins, and keep it open. While remote debugging is on, any local program can control that browser and whatever is signed in there. On WSL, install Linux Chrome and start it with `setsid google-chrome >/dev/null 2>&1 &` so it survives closing the terminal.
2. Open `chrome://inspect/#remote-debugging`, turn remote debugging on, and allow the connection when agy asks.
3. Turn it off, or close Chrome, when the task is done.

## Trigger Prompts

```text
Prepare a manual relay for agy: summarize this YouTube talk and list its main claims
with timestamps. I'll run it in agy and paste the answer back.
https://www.youtube.com/watch?v=<video-id>
```

```text
Get a second opinion from Codex on this caching design, and cross-check until you
agree or show me exactly where you disagree.
```

```text
Have a different vendor's agent review this branch with intent-driven-code-review
through cross-agent-relay.
```

## Example Output

The user asked for a summary of a (fictional) library launch talk and whether its migration claims match the official docs. The registry lists `youtube` for agy under `manual` (interactive sessions only), so the current agent (Claude Code) prepared a manual relay: the user ran the prompt in an interactive agy session with its browser and pasted the answer back. Claude Code took the checker role itself, reading the official docs. One approval covered the plan.

`.harness/exchanges/fastcache-talk-crosscheck-1.md`:

```markdown
# Cross-check: fastcache-talk-crosscheck-1

- Question: Do the migration claims in the fastcache 4.0 launch talk match the official docs?
- Answerer (A): agy (Google)
- Checker (B): Claude Code (Anthropic)
- Moderator: Claude Code (also a participant: AS_B)
- Plan approved: 2026-12-09 15:02; content covered: the talk URL, the docs URL; max calls: 6
- Calls used: 2 of 6, both to agy by manual relay (checks by Claude Code need no call)
- Exchange records: fastcache-talk-agy-1.md, fastcache-talk-agy-2.md

## Claims

| # | Claim | A | B | Evidence | Status |
|---|---|---|---|---|---|
| 1 | 4.0 replaces `cache.set(key, value, ttl)` with an options object | asserts | agree | talk 06:40; docs /migrate-4#set | agreed |
| 2 | The old API keeps working with a deprecation warning until 5.0 | asserts | agree | talk 08:15; docs /migrate-4#deprecations | agreed |
| 3 | Node 18 is still supported in 4.0 | asserts | disagree | docs /requirements: "Node 20 or later" | resolved |
| 4 | Redis cluster mode is twice as fast as 3.x | asserts | cannot verify | talk 21:30 shows a chart; docs give no numbers | unverified |

## Rounds

### Round 1

- B's check: agrees with 1 and 2; disputes 3 (docs require Node 20+); cannot verify 4 (no figures in the docs),
  so 4 is recorded as unverified and gets no further round.

### Round 2

- A's reply: on 3, rewatched 12:05: the speaker says "Node 18 support ends with 4.0", so 4.0 needs Node 20.
  Concedes 3.
- B's check: accepts the revised claim 3.

### Round 3

- not needed

## Outcome

- Result: CONSENSUS (claim 4 unverified: the talk states it, the docs give no numbers)
- Agreed answer: 4.0 changes `set()` to an options object, keeps the old API with a warning until 5.0,
  and requires Node 20 or later. The "2x faster cluster mode" figure is unverified.
- Open positions (if split): none
- Claims that changed during the rounds: 3 (Node 18 supported → Node 20 required)
```

The agent's reply ends with:

```text
Result: SUCCESS, Cross-check consensus (record: .harness/exchanges/fastcache-talk-crosscheck-1.md)
```

## Safety Notes

- The registry's `run` commands carry read-only flags for each CLI. Flags change between releases: check them against your installed version.
- The before-and-after comparison catches added, changed, and deleted files in the repository, including ignored ones by modification time, and changes to Git's own files (hooks, config, staging, commits, branches). It does not see actions outside the repository (web requests, scheduled jobs, messages), deleting an ignored file, or writes under `.harness/exchanges`. The run commands keep the web tools on, because research needs them, and agy has no switch for its scheduling and messaging tools (see `limits` in the registry). A file the user or an editor changes during the call, or Git files that other activity touches (`index` after a `git status`, `FETCH_HEAD` after a fetch), also show up; the skill reports them and asks what else ran.
- The other agent can open any file in the repository, not only the ones named in the prompt, and what it opens goes to its vendor, as does the output of read-only commands that Codex CLI runs itself. Only the prompt is checked for secrets. Keep secrets out of the repository, or do not delegate from a repository that holds them.
- The comparison leaves a few unreferenced objects in `.git/objects` (a copy of each changed or untracked file that is not ignored). Git removes them in its normal clean-up.
- The other CLIs keep their own session files in their own folders, as in any run of those tools.
- agy 1.5.27 starts interactive sessions in auto mode, which approves edits. For a manual or pane relay, switch it to plan mode first (`/browser` works there).
- agy's non-interactive mode may approve edits by default, so its entry adds plan mode and deny rules. In tests with agy 1.5.14 the deny rules blocked file writes and shell commands while reads still worked. The docs do not promise this, and agy also has edit, scheduling, and messaging tools that were not tested, so the Git check after every call stays.
- In non-interactive mode agy 1.5.14 could search Google but could not read a given URL or video; that is why those abilities are listed under `manual`.
- agy's `/browser` drives Chrome through remote debugging. While remote debugging is on, any local program can control that browser and its signed-in sessions: turn it on only for the task, or use a separate Chrome profile with no sign-ins.
- Capabilities marked `untested` (for example one added from a release note) should pass the skill's first-use test before you rely on them.
- Every call spends the other agent's quota. The skill puts a search budget in each prompt (`search_budget`, default 5) and can act as the checker itself to save calls.

## Works Well With

- `intent-driven-code-review`: a cross-vendor reviewer through Procedure C.
- `safe-agent-handover`: when a delegated agent hits its usage limit or a cross-check stalls.
- `shared-terminal`: runs another agent's interactive session in a pane you can watch (pane relay).

## Origin

Originally built by skysilver1223 as part of [herdr-agent-harness](https://github.com/skysilver1223/herdr-agent-harness), which runs several agents side by side in a terminal multiplexer. This skill brings its multi-agent idea to a single session with plain shell calls.

## License

MIT. See [LICENSE](LICENSE).
