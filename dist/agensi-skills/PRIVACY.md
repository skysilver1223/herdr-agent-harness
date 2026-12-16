# Privacy

Agent Workflow Skills is a set of instructions and templates. It has no server, no account, no hooks, no MCP servers, no script files, and no telemetry. The author receives no data from you.

## What stays on your machine

- Files the skills write: their records under `.harness/` in your project (reviews, handovers, Task files, attempt reports, exchange records); `AGENTS.md`, or a section of your `AGENTS.md` or `CLAUDE.md`, if you set up the workflow kit; the project files a Task tells `workflow-work` to change; Git worktrees for parallel Tasks, next to the repository; and temporary files for checks. You decide whether to commit them. Exchange records contain the prompts sent to other agents; add `.harness/exchanges/` to `.gitignore` if you do not want them in Git.
- Other agent CLIs you call through `cross-agent-relay` keep their own session files in their own folders, as in any run of those tools. agy's `/browser` also saves a screen recording of the browser session under `~/.gemini/antigravity-cli/brain/<session>/`.

## What can leave your machine

| Skill | Destination | What is sent |
|---|---|---|
| `cross-agent-relay` | the vendor of the agent CLI you approve (for example OpenAI for Codex CLI, Google for agy and Gemini CLI, GitHub for GitHub Copilot CLI); pages that agent fetches are requested from their own sites | the prompt you approved, shown to you in full or as a summary with its file path (in a cross-check, one approval covers the follow-up prompts, which carry the two agents' claims and evidence); the content of any file that agent opens while it answers (the repository, and other files on your machine if that CLI lets it read them); for Codex CLI, the output of the read-only shell commands it runs itself; and its web searches. Only the prompt is checked for common secret formats. The call uses your own account and quota with that vendor, and that vendor's terms and privacy policy apply. |

The other skills send nothing themselves. Your project's own test and build commands, which a worker or a review runs, use the network as they normally do. Your own coding agent (for example Claude Code) processes the conversation under its own terms, as it always does.

## shared-terminal (separate skill, not in the plugin)

If you install `shared-terminal` yourself: it writes terminal records under `.harness/terminal/`; commands typed into its pane appear in that shell's history, each with its end marker (for an SSH session, the history on the remote host); on a host you name for an SSH session it types each command you approve, followed by a short end marker (`echo` and `hostname`) that reports the exit code and host. In a local pane, read-only commands run without a separate approval, and some of them contact other machines: `ping`, `dig`, `kubectl get`, `describe`, and `logs`, and `docker` commands when Docker points at a remote daemon. HTTP requests to another machine wait for your approval.

## Children

The skills are developer tools and are not directed at children.

## Contact

Questions about this statement: https://github.com/skysilver1223/agent-workflow-skills/issues
