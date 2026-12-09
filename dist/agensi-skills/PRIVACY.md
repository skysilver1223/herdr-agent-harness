# Privacy

Agent Workflow Skills is a set of instructions and templates. It has no server, no account, no hooks, no MCP servers, no scripts, and no telemetry. The author receives no data from you.

## What stays on your machine

- Files the skills write in your project, all under `.harness/` (reviews, handovers, Task files, attempt reports, exchange and terminal records), plus `AGENTS.md` if you set up the workflow kit. You decide whether to commit them. Exchange records contain the prompts sent to other agents; add `.harness/exchanges/` to `.gitignore` if you do not want them in Git.
- Commands run in a shared terminal pane appear in that shell's history, as if you had typed them.

## What can leave your machine, and only after you approve it

| Skill | Destination | What is sent |
|---|---|---|
| `cross-agent-relay` | the vendor of the agent CLI you approve for the call (for example OpenAI for Codex CLI, Google for agy and Gemini CLI, GitHub for GitHub Copilot CLI) | the prompt shown to you before the call: the question, excerpts, and file paths that agent may read. The prompt is scanned for secrets first. The call uses your own account and quota with that vendor, and that vendor's terms and privacy policy apply. |
| `shared-terminal` | a host you name for an SSH session | the commands you approve, typed into that session |

The other skills send nothing anywhere. Your own coding agent (for example Claude Code) processes the conversation under its own terms, as it always does.

## Children

The skills are developer tools and are not directed at children.

## Contact

Questions about this statement: https://github.com/skysilver1223/agent-workflow-skills/issues
