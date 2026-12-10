---
name: safe-agent-handover
version: 1.0.0
description: Stops an AI coding session safely and writes a handover file that the next agent, model, or person can resume from without guessing. Use when a session is about to hit a usage or rate limit, the context window is nearly full, the same check keeps failing, a blocker needs a human decision, the agent crashed or timed out, or the user wants to stop or switch models or agents. Preserves the working tree untouched and records the exact Git state (branch, HEAD, git status --short -uall, git diff --stat, staged changes), the last failing command with a redacted log excerpt, blockers, approaches already tried, and one concrete Next Single Action. Also use to resume work from an existing handover file.
license: MIT
compatibility: Claude Code, Cursor, GitHub Copilot, Codex CLI, and any agent supporting SKILL.md in a Git repository
---

# Safe Agent Handover

An exception protocol, not a normal workflow step. When work has to stop mid-task, leave the working tree exactly as it is and write one file that lets whoever comes next continue with a single, concrete action.

**Hand over early.** Once a usage limit or a full context window actually hits, you may not be able to write anything. When you see a usage warning, or the context is close to full, write the handover while you still can.

## Reasons

Pick exactly one reason code. If several apply, use the one that actually stopped you.

| Code | When |
|---|---|
| `quota_exhausted` | A usage, billing, or rate limit is reached or about to be reached |
| `context_limit` | The context window is nearly full and the session needs a fresh start |
| `repeated_failure` | The same check fails 3 times with no new approach left to try |
| `blocker` | Progress needs a human decision, missing access, or outside input |
| `agent_error` | The agent or one of its tools crashed, hung, or timed out |
| `user_directed` | The user asked to stop, hand over, or switch to another model, agent, or person |

## Ground Rules

- **Preserve, don't clean up.** Do not discard, reset, revert, stash, or clean the working tree. Unfinished edits stay exactly where they are; the next worker needs them.
- **Stop editing.** Once you decide to hand over, make no more source changes. The only file you write is the handover file (create its folder if it does not exist).
- **Don't commit** unless the user asks you to.
- **Don't pick your successor.** Do not start or call another agent or model yourself. The user decides who takes over.
- **Never stop silently.** Do not abandon a task, or let anyone switch agents, without a handover file.
- **Redact secrets.** Replace tokens, keys, passwords, connection strings, and personal data in logs and command lines with `***REDACTED***`.

## Defaults

Paths named in the user's prompt win over these defaults.

| Setting | Default |
|---|---|
| Handover files | `.harness/handovers/<task>-handover-<N>.md` |
| Template | `templates/handover-template.md` in this skill folder |

## Procedure

### 1. Classify the reason

Choose one code from the table above.

### 2. Capture the Git state

Run these commands from the repository root (`cd "$(git rev-parse --show-toplevel)"`) and paste their output verbatim into the handover:

```bash
git rev-parse --abbrev-ref HEAD   # branch
git rev-parse HEAD                # commit the work is based on (full hash)
git status --short -uall          # every changed, staged, and untracked file
git diff --stat                   # unstaged changes
git diff --cached --stat          # staged changes
```

- Use `-uall`: without it, Git collapses a new folder into a single `?? folder/` line and the files inside it disappear from the record.
- `git diff --stat` shows unstaged changes only. Staged changes appear only with `--cached`, and untracked files only in `git status --short -uall` (lines starting with `??`).
- If an output is very long, keep the first 50 lines and note the total line count and how many were cut.
- Not a Git repository? Say so and list the files you changed by hand.

### 3. Capture the last verification

Record the last command you ran to check your work (tests, build, lint), its exit code, and a short log excerpt: only the lines that explain the failure, at most about 30. Redact secrets. If you ran no check, write `not run`.

### 4. Write the handover file

- Path: `<handover dir>/<task>-handover-<N>.md`. Create the folder if needed. Use the task ID from the intent document or the user as `<task>`. Without one, use the branch name with `/` replaced by `-`; in a detached HEAD or outside Git, use a short slug of the work, for example `fix-login`. `N` is the highest existing number for that task plus one. Never overwrite an earlier handover.
- Follow `templates/handover-template.md`. Fill every section; write `none` instead of leaving one empty.
- Be specific in Completed and Unfinished Work: name files, functions, and acceptance criteria.
- List approaches you already tried, so the next worker does not repeat them.
- Write exactly one **Next Single Action**: a single step concrete enough to start without reading anything else (a command to run, or a specific edit at `file:line`), plus how to tell it worked.
  - Too vague: "Continue implementing the export."
  - Good: "In `src/export/csv.ts:42`, replace `toLocaleString()` with `toISOString()`, then run `npm test -- export`. Done when all 8 tests pass."

### 5. Stop and report

Tell the user the reason, the handover file path, and the Next Single Action. If nobody has been named to take over (common for `quota_exhausted`, `blocker`, and `user_directed`), ask who should. Then stop working on the task and end your reply with exactly one line:

```text
Result: SUCCESS, Handover complete (reason: <code>)
```

## Resuming From a Handover

When you are the one taking over:

1. Read the newest handover file for the task (the highest `N`) and the intent document it points to, if any.
2. Check that the repository still matches the handover: from the repository root, `git rev-parse HEAD` and `git status --short -uall`. Ignore files in the handover folder (the handover itself is one) and any difference your workflow tells you to expect, such as its own status records or a commit it made; if anything else differs, tell the user what changed before you touch anything.
3. Do the Next Single Action first, confirm it worked, then continue normally. If your workflow says the handover is superseded (for example the plan was revised after it was written), use it only for the state of the work and the approaches already tried.
4. If you have to stop again, write a new handover with the next number. Do not edit the old one.

## Files in This Skill

- `templates/handover-template.md`: the handover file format, including a resume checklist for the next worker.
