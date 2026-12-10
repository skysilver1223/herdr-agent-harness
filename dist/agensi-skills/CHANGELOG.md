# Changelog

## 1.0.0 (2026-12)

First public release.

- `intent-driven-code-review`: read-only review against a written intent (Why, What, Write Scope, Not, Invariants), acceptance criteria, and a 7-axis policy. Re-runs claimed checks (in a temporary export when the branch is not checked out), records review independence, and writes a numbered review file.
- `safe-agent-handover`: stops a session safely for six reason codes, records the exact Git state and the last failing check, and leaves one Next Single Action for whoever resumes.
- `cross-agent-relay`: capability registry for Claude Code, Codex CLI, agy, Gemini CLI, GitHub Copilot CLI, and Grok Build with read-only run commands; delegation after approval and a secret scan; a before-and-after read-only check (content snapshot, modified files, Git's own files); cross-checks of up to 6 calls; manual and pane relays for capabilities that exist only in interactive sessions.
- `shared-terminal`: a tmux or Herdr pane beside the agent, local or over SSH, with end markers that report exit code and host, a pending-input check, and approval rules that are stricter on remote hosts.
- `spec-plan-work-review-kit`: `workflow-guide`, `workflow-spec`, `workflow-plan`, `workflow-work`. File-driven SPEC, Task contracts with statuses and history, two user-approved commit points, worktrees for parallel Tasks, and blocked and handover paths.
- Claude Code plugin `agent-workflow-skills` with a marketplace file, an icon, and directory listing links (documentation, support, privacy).
- `MANUAL.md` (full manual) and `PRIVACY.md` (what the skills run, send, and store).

Every skill went through independent reviews that walked its routines end to end in scratch repositories; the findings were fixed before release.
