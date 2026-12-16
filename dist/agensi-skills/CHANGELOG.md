# Changelog

## 1.0.4 (2026-12)

- The plugin no longer includes `shared-terminal`. The directory's policy check refused 1.0.3 for offering a general-purpose tool (one that runs any command) next to the plugin's scoped skills. The skill is unchanged on the `docs` branch and in the source; install it by copying. README and PRIVACY.md describe it in a separate section, and `cross-agent-relay` offers a pane relay only when it is installed.

## 1.0.3 (2026-12)

- The plugin now ships only what the skills need to run: skills, templates, policies, the relay registry, the README, PRIVACY.md, and licenses. MANUAL.md, CHANGELOG.md, and the per-skill READMEs moved to the `docs` branch of agent-workflow-skills, because the directory's automated review could not read that much text. Their content is unchanged.
- `workflow-guide` no longer points to the kit README for the setup commit; its own "Setting up a project" paragraph covers it.

## 1.0.2 (2026-12)

- Removed the icon file from the plugin. The directory's automated review asks plugins to ship no images they do not need; the listing keeps the icon it saved at first submission, and Claude Code does not use the file.

## 1.0.1 (2026-12)

- `cross-agent-relay`: the registry's run commands no longer set a permission mode or an approval flag (Claude Code, Codex CLI, Grok Build) or turn off questions (GitHub Copilot CLI), and agy's settings no longer pre-allow its URL reader, which `agy -p` did not offer anyway. Each stays read-only through its tool list, deny rules, or read-only sandbox. The rule now also forbids any permission mode other than plan. These commands were not re-tested against the CLIs after the change.
- README: states that a relay to Claude Code starts a second Claude Code, with its tools and settings.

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
