# Agent Workflow Skills

Six skills for getting reliable work out of AI coding agents, alone or several at once. Each skill is a folder with a `SKILL.md`, a README, templates, and an MIT license. They work in Claude Code, Codex CLI, GitHub Copilot, Cursor/Grok Build, and any agent that reads `SKILL.md` in a Git repository, and they need no runtime or extra dependencies.

| Skill | What it does |
|---|---|
| `intent-driven-code-review` | Read-only review against the change's written intent and acceptance criteria; re-runs the claimed checks and writes an APPROVED or CHANGES_REQUESTED review file. |
| `safe-agent-handover` | Stops a session safely (usage limit, full context, repeated failure) and writes a handover file the next agent resumes from. |
| `cross-agent-relay` | Hands a sub-task to the agent CLI best suited to it, read-only and after your approval, and cross-checks important answers with a second vendor. |
| `shared-terminal` | Runs commands in a tmux pane beside the agent, locally or over SSH, so you watch every command and its output and approve anything that changes state. |
| `spec-plan-work-review-kit/` | `workflow-guide`, `workflow-spec`, `workflow-plan`, `workflow-work`: an approved SPEC, small Task contracts, one worker per Task, evidence for every criterion, and an independent review. |

## Install as a Claude Code Plugin

```bash
claude plugin marketplace add <path-or-repository-with-this-marketplace>
claude plugin install agent-workflow-skills@agent-workflow-skills
```

## Install by Copying

Copy the skill folders you want into your agent's skills directory (for example `.claude/skills/`, `.agents/skills/`, or `.github/skills/`). For the kit, copy the four `workflow-*` folders together with `intent-driven-code-review` and `safe-agent-handover`. Each skill's README lists the locations for every agent.

## License

MIT. See [LICENSE](LICENSE).
