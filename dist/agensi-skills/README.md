# Agent Workflow Skills

Eight skills for getting reliable work out of AI coding agents, alone or several at once: four standalone skills and a four-skill workflow kit. Each skill is a folder with a `SKILL.md`, templates, and an MIT license; each standalone skill and the kit come with a README. They work in Claude Code, Codex CLI, GitHub Copilot, Cursor/Grok Build, and any agent that reads `SKILL.md` in a Git repository, and they need no runtime of their own: `cross-agent-relay` uses the agent CLIs you already have, and `shared-terminal` needs tmux (or Herdr).

| Skill | What it does |
|---|---|
| `intent-driven-code-review` | Read-only review against the change's written intent and acceptance criteria; re-runs the claimed checks and writes an APPROVED or CHANGES_REQUESTED review file. |
| `safe-agent-handover` | Stops a session safely (usage limit, full context, repeated failure) and writes a handover file the next agent resumes from. |
| `cross-agent-relay` | Hands a sub-task to the agent CLI best suited to it, read-only and after your approval, and cross-checks important answers with a second vendor. |
| `shared-terminal` | Runs commands in a tmux pane beside the agent, locally or over SSH, so you watch every command and its output and approve anything that changes state. |
| `spec-plan-work-review-kit/` | `workflow-guide`, `workflow-spec`, `workflow-plan`, `workflow-work`: an approved SPEC, small Task contracts, one worker per Task, evidence for every criterion, and an independent review. |

## Example Prompts

```text
Review the branch feat/csv-export against .harness/intents/task-007-intent.md.
```

```text
We're near the usage limit. Write a handover so another agent can pick this up.
```

```text
Ask Codex to research the current rate limits of the payments API, then cross-check
its answer with a second agent before we change our retry settings.
```

```text
Open a shared terminal, SSH to web-01, and help me find why the API service keeps restarting.
```

```text
Set up this project for the spec-plan-work-review workflow, then let's write the SPEC.
```

## What It Runs, Sends, and Stores

- **No hooks, MCP servers, scripts, background processes, or telemetry.** The plugin is Markdown and YAML instructions with templates. Everything happens through your agent, in your conversation.
- **Files:** the skills write only under `.harness/` in your project (reviews, handovers, Task files, reports, exchange and terminal records), plus `AGENTS.md` when you set up the workflow kit. Commits happen only when you agree.
- **Commands your agent runs:** Git commands (read-only except commits you approve), your project's own test and build commands when a review re-runs a claimed check, tmux or Herdr commands for the shared pane, and `ssh <host>` only for a host you name and approve.
- **Data that leaves your machine:** only when you approve it.
  - `cross-agent-relay` sends a prompt to another agent CLI you have installed and approved for that call, under your own account with that vendor. For example, Codex CLI sends to OpenAI, agy and Gemini CLI send to Google, and GitHub Copilot CLI sends to GitHub. Each prompt is scanned for secrets first and recorded under `.harness/exchanges/`.
  - `shared-terminal` sends the commands you approve to the host you named.
  - Nothing else is sent anywhere.
- **Permissions:** the skills never change your agent's permission settings and never use flags that bypass or auto-approve permissions. The non-interactive commands they use for other agents pair "don't ask" modes with read-only sandboxes, tool allow lists, or deny rules, so anything not allowed is refused rather than approved. Commands for the shared pane are sent as `tmux send-keys` or `herdr pane run`. Keep those out of your allow list, so your agent's permission prompt still shows you each one.

See [PRIVACY.md](PRIVACY.md) for details.

## Install as a Claude Code Plugin

```bash
# From GitHub
claude plugin marketplace add skysilver1223/agent-workflow-skills
claude plugin install agent-workflow-skills@agent-workflow-skills

# Or from a local copy of this repository
claude plugin marketplace add <path-to-this-folder>
```

After a plugin install, set a project up by asking your agent (for example "Set up this project for the spec-plan-work-review workflow"); the skills copy their templates from their own folders.

## Install by Copying

Copy the skill folders you want into your agent's skills directory (for example `.claude/skills/`, `.agents/skills/`, or `.github/skills/`). For the kit, copy the four `workflow-*` folders together with `intent-driven-code-review` and `safe-agent-handover`. Each skill's README lists the locations for every agent.

## Documentation

- [MANUAL.md](MANUAL.md): the full manual: installation for each agent, every skill's procedure, files, safety rules, and troubleshooting.
- [CHANGELOG.md](CHANGELOG.md): version history.
- Each skill folder has its own README with examples.

## Support

Report problems and ask questions in the issue tracker: https://github.com/skysilver1223/agent-workflow-skills/issues

## Origin

These skills were originally built by skysilver1223 as part of [herdr-agent-harness](https://github.com/skysilver1223/herdr-agent-harness), an agent harness that runs Claude Code, Codex CLI, and other agents side by side in a terminal multiplexer with specs, task contracts, evidence, and cross-vendor review. They were rewritten to work on their own, without that harness's CLI.

## License

MIT. See [LICENSE](LICENSE).
