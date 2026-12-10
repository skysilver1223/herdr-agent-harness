# Intent-Driven Code Review

**A read-only AI code review that judges a change against its written intent, including what it must *not* do, and re-runs the evidence instead of trusting it.**

## The Problem It Solves

AI coding agents often report "all tests pass" when they don't, or quietly change things outside the task. Generic review prompts catch style issues but not scope drift, because they never see what the change was supposed to do. This skill gives the reviewer that context and a fixed procedure:

- **Not gate.** The intent document lists what the task deliberately excludes. Violating any of it means `CHANGES_REQUESTED`, even if every test passes.
- **Evidence cross-check.** Every acceptance criterion gets a row: the author's claim next to a fresh re-run. A mismatch means `CHANGES_REQUESTED`.
- **7 review axes.** requirement_coverage, correctness, regression_risk, security_and_secrets, maintainability, verification_quality, intent_alignment, plus your own project-specific points. Any `FAIL` means `CHANGES_REQUESTED`.
- **Read-only.** The reviewer writes one numbered review file and never edits your code.
- **No runtime.** Only Git plus Markdown and YAML files. Nothing to install, no CLI, no API keys.

Cross-vendor review (a reviewer from a different vendor than the author) is recommended and recorded in every review, but it is not required. It works with a single agent too.

## Requirements

- A coding agent that can run shell commands and Git in your repository: Claude Code, Cursor, GitHub Copilot (agent mode or CLI), Codex CLI, or similar.
- Not designed for chat-only apps that cannot see or run your local repository.

## What's Inside

```text
intent-driven-code-review/
├── SKILL.md                     # the skill the agent follows
├── policies/review-policy.yaml  # axes, immediate-rejection rules, independence, re-run settings
├── templates/intent-template.md # write this before implementation
├── templates/review-template.md # the review file format
├── README.md
└── LICENSE
```

## Install

Copy the `intent-driven-code-review` folder into your agent's skills directory.

| Agent | Project-level location | Personal location |
|---|---|---|
| Claude Code | `.claude/skills/intent-driven-code-review/` | `~/.claude/skills/intent-driven-code-review/` |
| Cursor desktop app (now Grok Build) | `.cursor/skills/intent-driven-code-review/` | `~/.cursor/skills/intent-driven-code-review/` |
| Grok Build terminal (formerly Cursor CLI) | `.grok/skills/intent-driven-code-review/` | `~/.grok/skills/intent-driven-code-review/` or `~/.agents/skills/intent-driven-code-review/` |
| GitHub Copilot | `.github/skills/intent-driven-code-review/` (also reads `.agents/skills/` and `.claude/skills/`) | `~/.copilot/skills/intent-driven-code-review/` or `~/.agents/skills/intent-driven-code-review/` |
| Codex CLI and other agents | `.agents/skills/intent-driven-code-review/` | `~/.agents/skills/intent-driven-code-review/` |

Run these from your project root. They assume the `intent-driven-code-review` folder is in the current directory, which is what the skill's ZIP unpacks to. From a clone or the full pack, put its path in front, for example `cp -r ~/agent-workflow-skills/intent-driven-code-review .claude/skills/`.

```bash
# Claude Code, project-level
mkdir -p .claude/skills
cp -r intent-driven-code-review .claude/skills/

# GitHub Copilot and Codex CLI both read .agents/skills/
mkdir -p .agents/skills
cp -r intent-driven-code-review .agents/skills/

# Cursor desktop app
mkdir -p .cursor/skills
cp -r intent-driven-code-review .cursor/skills/
```

Tip: `~/.agents/skills/` is a personal location shared by Codex CLI, GitHub Copilot, and the Grok Build terminal; one copy there covers all three.

Optional project setup:

```bash
mkdir -p .harness/intents .harness/reviews .harness/policies
# Customize the policy for this project (axes, project_focus, enforcement)
cp .claude/skills/intent-driven-code-review/policies/review-policy.yaml .harness/policies/
# Plugin install: ask "Copy the review policy into .harness/policies/ so I can customize it" instead.
# Commit the copy: a review treats an uncommitted policy file as a change to report.
```

## Trigger Prompts

```text
Review my current branch against .harness/intents/task-012-intent.md.
```

```text
Codex just finished the rate-limiter change. Do an intent-driven code review of the
diff from main, re-run the acceptance criteria, and write the review file.
```

```text
Before I merge feat/export-csv, check that it doesn't touch anything listed under Not
and give me APPROVED or CHANGES_REQUESTED.
```

## Example Output

The intent for `task-012` (per-user rate limiting) says under **Not**: "Do not change authentication or session handling." The author agent edited the auth middleware anyway and reported every check as passing.

`.harness/reviews/task-012-review-1.md`:

```markdown
Verdict: CHANGES_REQUESTED

# Review: task-012-review-1

## Summary

- Task: task-012 (add per-user rate limiting to the public API)
- Intent: `.harness/intents/task-012-intent.md`
- Change: `3f9c2a1..8d41e07` on `feat/rate-limit` (uncommitted changes included: no)
- Reviewed: 2026-12-09
- Reviewer: Claude Code
- Author: Codex CLI (source: intent `Author agent` field and the commit trailer)
- Review level: cross_provider
- Policy: `.harness/policies/review-policy.yaml` (project copy)
- Unverified criteria: none

## Scope Check

- Files changed: 5 (all inside Write Scope: no)
- Outside Write Scope: `src/middleware/auth.ts`
- Excluded as review records or re-run output: none
- Not items violated: "Do not change authentication or session handling".
  `src/middleware/auth.ts:41-58` now skips token refresh for rate-limited requests.
- Invariants: "Session handling is unchanged" is broken (same lines; AC-002 fails).

## Evidence Cross-Check

| Criterion | Author claim | Re-run result | Diff supports it | Judgment |
|---|---|---|---|---|
| AC-001 `npm test -- rate-limit` | PASS (12 tests) | exit 0, 12 passed | yes | OK |
| AC-002 `npm test -- auth` | PASS | exit 1, 1 failed: "refreshes expired token" | no | Mismatch; Not met |
| AC-003 manual: 101st request within a minute returns 429 with Retry-After | PASS | 429 returned, `Retry-After: 37` | yes | OK |

Files created or changed by re-runs: `coverage/` (untracked test coverage output)

## Review Axes

| Axis | Result | Evidence |
|---|---|---|
| requirement_coverage | FAIL | AC-002 fails on re-run |
| correctness | PASS | Sliding-window counter handles the window boundary (`src/rate-limit/window.ts:22`) |
| regression_risk | FAIL | Skipping token refresh breaks long-lived sessions under load |
| security_and_secrets | PASS | No secrets; the Redis URL is read from the environment |
| maintainability | PASS | Follows the existing middleware pattern in `src/middleware/` |
| verification_quality | FAIL | The report claims AC-002 passed; it does not |
| intent_alignment | FAIL | Touches a Not item (see Scope Check) |

## Immediate Rejection Check

- [x] intent_not_violation: the change violates an item listed under Not
- [ ] security_and_secrets_finding: a secret is exposed or a serious security flaw is introduced
- [x] evidence_mismatch: a claimed result differs from the diff or a re-run
- [x] unmet_acceptance_criterion: an acceptance criterion is not satisfied

## Earlier Change Requests

none (first review)

## Change Requests

1. Revert all changes to `src/middleware/auth.ts`.
2. Read the user ID from `req.user` (set by the auth middleware) in
   `src/middleware/rate-limit.ts`, and register the rate limiter after the auth
   middleware in `src/app.ts`.
3. Re-run `npm test -- auth` and confirm "refreshes expired token" passes.
4. Correct the AC-002 row in the author report so it shows the real result.

## Remaining Risks and Non-blocking Suggestions

- When Redis is unreachable, the in-memory fallback allows unlimited requests.
  Consider failing closed in a follow-up task (outside this task's scope).
```

The agent's reply ends with:

```text
Result: SUCCESS, Verdict: CHANGES_REQUESTED
```

## Customize

- **Project-specific checks:** copy the policy to `.harness/policies/review-policy.yaml` and add items to `project_focus`.
- **Require a reviewer from a different vendor:** set `review.independence.enforcement: block`. The review then stops with `BLOCKED` when the reviewer is from the same vendor as the author, or the author is unknown. The default `warn` only records the review level.
- **Different folders:** name them in your prompt, for example "write the review to docs/reviews/".

## Origin

Originally built by skysilver1223 as part of [herdr-agent-harness](https://github.com/skysilver1223/herdr-agent-harness) and rewritten to run without its CLI or terminal multiplexer: plain Git plus Markdown and YAML files.

## License

MIT. See [LICENSE](LICENSE).
