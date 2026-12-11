# Agent Workflow Skills

Eight skills for getting reliable work out of AI coding agents, alone or several at once: four standalone skills and a four-skill workflow kit. Each skill is a folder with a `SKILL.md`, templates, and an MIT license; each standalone skill and the kit come with a README. They work in Claude Code, Codex CLI, GitHub Copilot, Cursor/Grok Build, and any agent that reads `SKILL.md` in a Git repository, and they need no runtime of their own: `cross-agent-relay` uses the agent CLIs you already have, and `shared-terminal` needs tmux (or Herdr). Every skill needs an agent that can run shell commands and Git in your local repository; they are not designed for chat-only apps.

| Skill | What it does |
|---|---|
| `intent-driven-code-review` | Read-only review against the change's written intent and acceptance criteria; re-runs the claimed checks and writes an APPROVED or CHANGES_REQUESTED review file. |
| `safe-agent-handover` | Stops a session safely (usage limit, full context, repeated failure) and writes a handover file the next agent resumes from. |
| `cross-agent-relay` | Hands a sub-task to the agent CLI best suited to it, read-only and after your approval, and cross-checks important answers with a second agent, preferably from another vendor. |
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

- **No hooks, MCP servers, script files, or telemetry, and no service of its own.** The plugin is Markdown and YAML instructions with templates. Your agent runs the commands, in your conversation. Two things run outside it: the shared pane (outside tmux a detached tmux session named `st-<nonce>`, which you attach to and which stays open until it is closed) and, for an approved call, the other agent's CLI, whose command is shown to you first.
- **Files:** the skills keep their own records under `.harness/` in your project (reviews, handovers, Task files, reports, exchange and terminal records). They also write:
  - `AGENTS.md`, or a section of your existing `AGENTS.md` or `CLAUDE.md`, when you set up the workflow kit;
  - the project files in a Task's write scope, when `workflow-work` implements that Task;
  - one Git worktree and branch per parallel Task, next to the repository, merged and removed after you confirm the Task;
  - temporary data for checks: a marker file and unreferenced Git objects for the relay's before-and-after comparison, and, if you agree, an export of a branch to a temporary folder for a review re-run.

  Your own test and build commands write what they normally write. Other agent CLIs keep their own session files in their own folders. Commits happen only when you agree.
- **Commands your agent runs:**
  - Git commands: reading history and diffs; a throwaway snapshot through a temporary index for the relay check; commits, only when you agree; and for parallel Tasks a worktree and branch that are merged after the `done` commit you agreed to.
  - Your project's own test and build commands, when a worker checks its Task or a review re-runs a claimed check.
  - The other agent CLIs in your registry, one approved call or cross-check plan at a time (and `<binary> --version`, to see which are installed). For Claude Code this starts a second Claude Code: `claude -p` with only the Read, Grep, Glob, WebSearch, and WebFetch tools, WebSearch and WebFetch pre-allowed with `--allowedTools`, no MCP servers, and no permission mode, run in your project with your own settings and hooks. You see and approve the exact command before each call; the command ships in `cross-agent-relay/agents.example.yaml`.
  - tmux or Herdr commands that open the shared pane and type into it. The shell commands run in that pane: read-only ones directly in a local pane, all others after your approval.
  - `ssh <host>`, only for a host you name and approve.
- **Data that leaves your machine:**
  - `cross-agent-relay` calls another agent CLI only after you approve the call, or the cross-check plan it belongs to (at most 6 calls). The call runs under your own account with that vendor: for example, Codex CLI sends to OpenAI, agy and Gemini CLI send to Google, and GitHub Copilot CLI sends to GitHub. The vendor receives the prompt, the content of any file the other agent opens while it answers (it can read the repository, and the run commands do not limit it to the files named in the prompt), the output of read-only shell commands it runs itself (Codex CLI), and its web searches. Pages it fetches are requested from their own sites. The prompt is checked for common secret formats first and recorded under `.harness/exchanges/`. The files the other agent opens are not checked.
  - `shared-terminal`, on a remote host, types each command you approve, followed by a short end marker that prints the exit code and host name. In a local pane, read-only commands run without a separate approval. Some of them contact other machines: `ping`, `dig`, `kubectl get`, `describe`, and `logs`, and `docker` commands when Docker points at a remote daemon. HTTP requests to another machine wait for your approval.
  - Your own test and build commands use the network as they normally do.
  - The skills send nothing to the author or to any other service.
- **Permissions:** the skills never edit a settings file or allow list of any agent, and never use a flag that skips, turns off, or automatically answers permission prompts, sets a permission mode other than plan, or turns on an auto-approve or accept-edits mode. Each non-interactive command for another agent is built to keep that one call to reading: a read-only sandbox (Codex CLI, Grok Build), a short list of read and web tools (Claude Code, GitHub Copilot CLI), or plan mode with deny rules passed for that call only (agy). The Gemini CLI entry ships disabled and relies on that CLI refusing whatever needs approval when nobody is there to answer. What these commands allow without asking is reading files, searching, web search or fetch, and, for Codex CLI, shell commands inside its read-only sandbox. One gap is known: agy also has scheduling, messaging, and subagent tools that its command has no rule for, and whether plan mode blocks them, or its file-edit tool, was not tested; the skill tells you so when it asks for approval. These limits belong to each CLI and can change between releases; for agy they were observed, not documented, which is why the skill also compares the repository before and after every call.
- **The shared pane and your allow list:** a pane is not a way around your agent's permission rules or sandbox, and the skill must not send a command your rules would deny. Text reaches the pane through `tmux send-keys`, or in Herdr through `herdr pane run`, `herdr pane send-keys`, `herdr agent start`, and `herdr agent prompt`. Keep these, and broader rules that cover them such as `tmux *` or `herdr *`, out of your allow list, so your agent's permission prompt still shows you each one. In a permission mode that does not prompt, only the skill's own approval rules apply.

See [PRIVACY.md](PRIVACY.md) for details.

## Install as a Claude Code Plugin

```bash
# From GitHub
claude plugin marketplace add skysilver1223/agent-workflow-skills
claude plugin install agent-workflow-skills@agent-workflow-skills

# Or from a local copy of this repository
claude plugin marketplace add <path-to-this-folder>
claude plugin install agent-workflow-skills@agent-workflow-skills
```

After a plugin install, set a project up by asking your agent (for example "Set up this project for the spec-plan-work-review workflow"); the skills copy their templates from their own folders.

## Install by Copying

Copy the skill folders you want into your agent's skills directory (for example `.claude/skills/`, `.agents/skills/`, or `.github/skills/`). For the kit, copy the four `workflow-*` folders together with `intent-driven-code-review` and `safe-agent-handover`. Each skill's README (on the `docs` branch, see below) lists the locations for every agent.

## Documentation

The plugin itself ships only what the skills need to run. The longer documents live on this repository's `docs` branch, which is the full source tree:

- [MANUAL.md](https://github.com/skysilver1223/agent-workflow-skills/blob/docs/MANUAL.md): the full manual: installation for each agent, every skill's procedure, files, safety rules, and troubleshooting.
- [CHANGELOG.md](https://github.com/skysilver1223/agent-workflow-skills/blob/docs/CHANGELOG.md): version history.
- A README with examples for each standalone skill and for the kit, for example [cross-agent-relay/README.md](https://github.com/skysilver1223/agent-workflow-skills/blob/docs/cross-agent-relay/README.md) and [spec-plan-work-review-kit/README.md](https://github.com/skysilver1223/agent-workflow-skills/blob/docs/spec-plan-work-review-kit/README.md).

## Support

Report problems and ask questions in the issue tracker: https://github.com/skysilver1223/agent-workflow-skills/issues

## Origin

These skills were originally built by skysilver1223 as part of [herdr-agent-harness](https://github.com/skysilver1223/herdr-agent-harness), an agent harness that runs Claude Code, Codex CLI, and other agents side by side in a terminal multiplexer with specs, task contracts, evidence, and cross-vendor review. They were rewritten to work on their own, without that harness's CLI.

## License

MIT. See [LICENSE](LICENSE).
