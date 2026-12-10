# Safe Agent Handover

**A standard way for an AI coding session to stop safely mid-task and leave a handover file that the next agent, model, or person can resume from in one step.**

## The Problem It Solves

AI coding sessions stop at the worst moments: a usage limit hits, the context window fills up, a test keeps failing, the agent crashes, or you decide to switch models. What usually follows is a half-edited working tree, no record of what was tried, and a new session that starts by re-reading everything and repeating the same mistakes. This skill turns the stop into a protocol:

- **Nothing is lost.** The working tree is preserved as is: no reset, no stash, no cleanup.
- **The exact Git state is recorded.** Branch, HEAD, `git status --short -uall`, `git diff --stat`, and staged changes, pasted verbatim.
- **The failure is captured.** The last check that ran, its exit code, and a short log excerpt with secrets redacted.
- **One concrete next step.** A single "Next Single Action" with a done-condition, instead of "continue where I left off".
- **Both sides are covered.** The same skill tells the next agent how to verify the state and resume.
- **No runtime.** Only Git plus a Markdown file. Nothing to install.

Six reason codes: `quota_exhausted`, `context_limit`, `repeated_failure`, `blocker`, `agent_error`, `user_directed`.

## Requirements

- A coding agent that can run shell commands and Git in your repository: Claude Code, Cursor, GitHub Copilot (agent mode or CLI), Codex CLI, or similar.
- Not designed for chat-only apps that cannot see or run your local repository.

## What's Inside

```text
safe-agent-handover/
├── SKILL.md                        # the protocol the agent follows (handing over and resuming)
├── templates/handover-template.md  # the handover file format
├── README.md
└── LICENSE
```

## Install

Copy the `safe-agent-handover` folder into your agent's skills directory.

| Agent | Project-level location | Personal location |
|---|---|---|
| Claude Code | `.claude/skills/safe-agent-handover/` | `~/.claude/skills/safe-agent-handover/` |
| Cursor desktop app (now Grok Build) | `.cursor/skills/safe-agent-handover/` | `~/.cursor/skills/safe-agent-handover/` |
| Grok Build terminal (formerly Cursor CLI) | `.grok/skills/safe-agent-handover/` | `~/.grok/skills/safe-agent-handover/` or `~/.agents/skills/safe-agent-handover/` |
| GitHub Copilot | `.github/skills/safe-agent-handover/` (also reads `.agents/skills/` and `.claude/skills/`) | `~/.copilot/skills/safe-agent-handover/` or `~/.agents/skills/safe-agent-handover/` |
| Codex CLI and other agents | `.agents/skills/safe-agent-handover/` | `~/.agents/skills/safe-agent-handover/` |

Run these from your project root. They assume the `safe-agent-handover` folder is in the current directory, which is what the skill's ZIP unpacks to. From a clone or the full pack, put its path in front, for example `cp -r ~/agent-workflow-skills/safe-agent-handover .claude/skills/`.

```bash
# Claude Code, project-level
mkdir -p .claude/skills
cp -r safe-agent-handover .claude/skills/

# GitHub Copilot and Codex CLI both read .agents/skills/
mkdir -p .agents/skills
cp -r safe-agent-handover .agents/skills/

# Cursor desktop app
mkdir -p .cursor/skills
cp -r safe-agent-handover .cursor/skills/
```

Tip: `~/.agents/skills/` is a personal location shared by Codex CLI, GitHub Copilot, and the Grok Build terminal; one copy there covers all three.

Handover files go to `.harness/handovers/` by default; the folder is created when the first handover is written. Name another folder in your prompt if you prefer.

## Trigger Prompts

```text
I'm about to hit my usage limit. Write a handover so another agent can pick this up.
```

```text
These tests have failed three times in a row. Stop and write a handover; don't try anything else.
```

```text
Resume task-021 from the latest handover in .harness/handovers/.
```

## Example Output

The agent saw a usage warning while building a CSV export, so it handed over before the limit hit.

`.harness/handovers/task-021-handover-1.md`:

````markdown
# Handover: task-021-handover-1

- Task: task-021 (CSV export for the reports page)
- Handed over: 2026-12-09 16:42 UTC
- From: Claude Code
- To: undecided (user to choose)
- Reason: quota_exhausted
- Intent: `.harness/intents/task-021-intent.md`

## 1. Completed Work

- Done and verified: `GET /reports/:id/export.csv` returns a CSV with the correct
  headers; the streaming writer handled 50,000 rows in 1.8 s in a local benchmark.
- Files created or changed: `src/reports/export.ts` (new), `src/reports/routes.ts`,
  `test/reports/export.test.ts` (new)

## 2. Unfinished Work and Git State

- Not finished yet: dates are written in local time instead of ISO 8601 UTC (AC-003);
  the README section for the export endpoint is not written (AC-004).
- Branch and HEAD: `feat/csv-export` at `a71c9e2f04b6d1c8e93a57b20d4f6e18c9a3b7d5`

`git status --short -uall`

```text
A  src/reports/export.ts
 M src/reports/routes.ts
?? test/reports/export.test.ts
```

`git diff --stat` (unstaged changes)

```text
 src/reports/routes.ts | 14 ++++++++++++--
 1 file changed, 12 insertions(+), 2 deletions(-)
```

`git diff --cached --stat` (staged changes)

```text
 src/reports/export.ts | 96 ++++++++++++++++++++++++++++++++++++++
 1 file changed, 96 insertions(+)
```

## 3. Last Verification and Error Log

- Last command: `npm test -- reports/export`
- Exit code: 1
- What failed and why (best current understanding): `formatRow()` calls
  `toLocaleString()`, so the output depends on the machine's time zone.

```text
FAIL test/reports/export.test.ts
  ● export › formats dates as ISO 8601 UTC
    Expected: "2026-03-01T09:00:00.000Z"
    Received: "3/1/2026, 6:00:00 PM"
      at Object.<anonymous> (test/reports/export.test.ts:58:31)
Tests: 1 failed, 7 passed, 8 total
```

## 4. Blockers and Open Questions

- Needs a decision or outside input: AC-004. Should the README say that exports
  above 50,000 rows have not been benchmarked? Ask the user.
- Constraints discovered: the intent's Not section says "do not add new
  dependencies", so no date library; use `Date.prototype.toISOString()`.
- Approaches already tried (do not repeat): none; the failure was seen once and the
  cause is identified.

## 5. Next Single Action

> **Next step:** In `src/reports/export.ts:42`, replace `row.createdAt.toLocaleString()`
> with `row.createdAt.toISOString()`, then run `npm test -- reports/export`.
>
> **Done when:** all 8 tests pass.

## Resume Checklist (for the next worker)

- [ ] `git rev-parse HEAD` prints `a71c9e2f04b6d1c8e93a57b20d4f6e18c9a3b7d5`
- [ ] `git status --short -uall` matches section 2 (ignore files in the handover folder and changes your workflow expects)
- [ ] Read the intent document, if one is listed
- [ ] Do the Next Single Action before anything else (unless your workflow says this handover is superseded)
````

The agent's reply ends with:

```text
Result: SUCCESS, Handover complete (reason: quota_exhausted)
```

## Works Well With

`intent-driven-code-review`: the handover points to the same `.harness/intents/` document, so the agent that finishes the task can be reviewed against the original intent.

## Origin

Originally built by skysilver1223 as part of [herdr-agent-harness](https://github.com/skysilver1223/herdr-agent-harness) and rewritten to run without its CLI or terminal multiplexer: plain Git plus Markdown files.

## License

MIT. See [LICENSE](LICENSE).
