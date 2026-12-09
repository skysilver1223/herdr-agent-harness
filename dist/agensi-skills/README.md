# Agent Workflow Skills

Eight skills for getting reliable work out of AI coding agents, alone or several at once: four standalone skills and a four-skill workflow kit. Each skill is a folder with a `SKILL.md`, templates, and an MIT license; each standalone skill and the kit come with a README. They work in Claude Code, Codex CLI, GitHub Copilot, Cursor/Grok Build, and any agent that reads `SKILL.md` in a Git repository, and they need no runtime of their own: `cross-agent-relay` uses the agent CLIs you already have, and `shared-terminal` needs tmux (or Herdr).

| Skill | What it does |
|---|---|
| `intent-driven-code-review` | Read-only review against the change's written intent and acceptance criteria; re-runs the claimed checks and writes an APPROVED or CHANGES_REQUESTED review file. |
| `safe-agent-handover` | Stops a session safely (usage limit, full context, repeated failure) and writes a handover file the next agent resumes from. |
| `cross-agent-relay` | Hands a sub-task to the agent CLI best suited to it, read-only and after your approval, and cross-checks important answers with a second vendor. |
| `shared-terminal` | Runs commands in a tmux pane beside the agent, locally or over SSH, so you watch every command and its output and approve anything that changes state. |
| `spec-plan-work-review-kit/` | `workflow-guide`, `workflow-spec`, `workflow-plan`, `workflow-work`: an approved SPEC, small Task contracts, one worker per Task, evidence for every criterion, and an independent review. |

## Install as a Claude Code Plugin

```bash
# From a local copy of this folder (its .claude-plugin/ holds the marketplace file)
claude plugin marketplace add <path-to>/agensi-skills
claude plugin install agent-workflow-skills@agent-workflow-skills
```

`claude plugin marketplace add <owner>/<repo>` finds a marketplace only at the repository root (`.claude-plugin/marketplace.json`). To install straight from GitHub, publish this folder as the root of its own repository.

## Install by Copying

Copy the skill folders you want into your agent's skills directory (for example `.claude/skills/`, `.agents/skills/`, or `.github/skills/`). For the kit, copy the four `workflow-*` folders together with `intent-driven-code-review` and `safe-agent-handover`. Each skill's README lists the locations for every agent.

## Documentation

- [MANUAL.md](MANUAL.md): the full manual: installation for each agent, every skill's procedure, files, safety rules, and troubleshooting.
- [CHANGELOG.md](CHANGELOG.md): version history.
- Each skill folder has its own README with examples.

## Origin

These skills were originally built by skysilver1223 as part of [herdr-agent-harness](https://github.com/skysilver1223/herdr-agent-harness), an agent harness that runs Claude Code, Codex CLI, and other agents side by side in a terminal multiplexer with specs, task contracts, evidence, and cross-vendor review. They were rewritten to work on their own, without that harness's CLI.

## License

MIT. See [LICENSE](LICENSE).
