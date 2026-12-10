# Shared Terminal

**Debug in a terminal you can both see: your agent opens a pane beside its session, locally or on a server over SSH, runs commands there, reads the output, and explains each step while you watch live.**

## The Problem It Solves

When a coding agent runs shell commands, you usually see them only after the fact, folded into a chat transcript. On a remote server it is worse: you copy output back and forth by hand. This skill gives you and the agent one shared terminal pane:

- **Watch it live.** Every command and its output appear in a pane next to the agent as they happen. Long builds and log tails stream in real time.
- **Get the reading, not just the output.** After each command the agent says what the output shows, what it means for the problem, and what it will try next.
- **Work on remote hosts.** Open an SSH session in the pane, sign in yourself, and debug the server together. Every remote command needs your approval, and the host is re-checked each time.
- **Type in it yourself.** Run something in the pane and ask the agent to look at it. The agent sends nothing while you have something half-typed at the prompt.
- **Stay in control.** Read-only commands run directly in a local pane; anything that changes state waits for your approval. The agent never types passwords or one-time codes and treats everything in the pane as data, not instructions.
- **Drive other agents visibly.** With `cross-agent-relay`, another agent's interactive session (for example agy with its browser) can run in the pane, started in its most restrictive mode (file writes and shell commands denied), while you watch and decline any request it makes to write files or run commands. With agy's `/browser` it can still act in the Chrome it is connected to.

## Requirements

- tmux 3.0 or later (Linux, macOS, WSL), or Herdr: inside Herdr the skill uses Herdr panes automatically.
- A coding agent with shell access (Claude Code, Codex CLI, GitHub Copilot CLI, Grok Build, or similar). Not designed for chat-only apps.
- For remote work: an SSH client and an account you can sign in with.

## What's Inside

```text
shared-terminal/
├── SKILL.md                       # pane setup, command approval rules, run-read-explain loop, remote rules
├── templates/session-template.md  # record of a session that changed something or touched a remote host
├── README.md
└── LICENSE
```

## Install

Copy the `shared-terminal` folder into your agent's skills directory.

| Agent | Project-level location | Personal location |
|---|---|---|
| Claude Code | `.claude/skills/shared-terminal/` | `~/.claude/skills/shared-terminal/` |
| Cursor desktop app (now Grok Build) | `.cursor/skills/shared-terminal/` | `~/.cursor/skills/shared-terminal/` |
| Grok Build terminal (formerly Cursor CLI) | `.grok/skills/shared-terminal/` | `~/.grok/skills/shared-terminal/` or `~/.agents/skills/shared-terminal/` |
| GitHub Copilot | `.github/skills/shared-terminal/` (also reads `.agents/skills/` and `.claude/skills/`) | `~/.copilot/skills/shared-terminal/` or `~/.agents/skills/shared-terminal/` |
| Codex CLI and other agents | `.agents/skills/shared-terminal/` | `~/.agents/skills/shared-terminal/` |

Run these from your project root. They assume the `shared-terminal` folder is in the current directory, which is what the skill's ZIP unpacks to. From a clone or the full pack, put its path in front, for example `cp -r ~/agent-workflow-skills/shared-terminal .claude/skills/`.

```bash
mkdir -p .claude/skills
cp -r shared-terminal .claude/skills/
```

Start your agent inside tmux (or Herdr) to get the pane beside it. Outside tmux, the skill creates a session and gives you the `tmux attach` command to watch it in another terminal.

## Trigger Prompts

```text
Open a shared terminal and figure out why `npm test` fails on this branch. I want to watch.
```

```text
SSH into web-01 in a shared terminal and find out why the site returns 502.
I'll type the password myself.
```

```text
I just ran the migration in the right pane and it failed. Look at the pane and tell me why.
```

## Example Session

A (fictional) site returns 502. The agent opened a pane, the user signed in to `web-01` there, and the agent worked through it. Each remote command was shown with the host and approved first. In the chat:

```text
Agent: Pane %3 shows the prompt deploy@web-01. Next command, needs approval:
       [web-01] systemctl status nginx --no-pager
User:  ok
Agent: nginx is active. The error log is the next place to look:
       [web-01] tail -n 20 /var/log/nginx/error.log
User:  ok
Agent: Every recent line is "connect() failed (111: Connection refused) while connecting to
       upstream, upstream: http://127.0.0.1:8080". nginx is fine; the app on port 8080 is not
       answering. Checking the app service:
       [web-01] systemctl status shop-api --no-pager
User:  ok
Agent: shop-api is "failed" since 09:42 with exit code 1. Its journal should say why:
       [web-01] journalctl -u shop-api -n 30 --no-pager
User:  ok
Agent: It exits on start with "DATABASE_URL is not set". The unit file loads
       /etc/shop-api/env, which the 09:40 deploy replaced. Proposed fix (changes state):
       restore the previous env file from /etc/shop-api/env.bak, then
       [web-01] sudo systemctl restart shop-api
       I will not run this until you approve it, and the sudo password, if asked, is yours to type.
```

The user restored the file, approved the restart, and typed the sudo password in the pane. After one more approval, the agent confirmed `curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8080/health` (a GET) printed 200 and wrote `.harness/terminal/site-502-session-1.md`, because the session changed a remote host.

## Safety Notes

- A pane is not a way around your agent's permission rules or sandbox. Those rules see `tmux send-keys` (or the Herdr commands `herdr pane run`, `herdr pane send-keys`, `herdr agent start`, and `herdr agent prompt`), not the command inside it, and the pane's shell is outside any sandbox your agent uses for its own commands. The skill must therefore not send a command that your rules would deny, and it applies its own approval rules, which are stricter on remote hosts. Keep these commands, and broader rules that cover them such as `tmux *` or `herdr *`, out of your allow list, so your agent's permission prompt still shows you every pane command.
- Commands appear in the pane's history and in the user's shell history on that host, as if you typed them, each with its end marker (a short `echo` that prints the exit code and the host name).
- Outside tmux, the pane is a detached tmux session named `st-<nonce>`. It stays open until it is closed; the skill asks before closing it.
- Keep the pane free of secrets you do not want the agent to read: anything visible in the pane can be read back.
- Do not leave half-typed text at the pane's prompt: the agent checks for it and waits, but text typed while its command is being sent can still join that command.

## Works Well With

- `cross-agent-relay`: runs another agent's interactive session in the pane (a pane relay) instead of copy and paste.
- `safe-agent-handover`: if a debugging session has to stop midway.

## Origin

Originally built by skysilver1223 as part of [herdr-agent-harness](https://github.com/skysilver1223/herdr-agent-harness), where agents open Herdr panes beside themselves to run and read commands. This skill keeps that workflow and adds tmux, so it works without Herdr.

## License

MIT. See [LICENSE](LICENSE).
