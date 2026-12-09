# Terminal Session: {{TASK}}-session-{{N}}

<!-- Save as .harness/terminal/{{TASK}}-session-{{N}}.md. Never overwrite an earlier record.
     Replace secrets with ***REDACTED***. -->

- Task: {{TASK}}
- Date: {{DATE_TIME}}
- Agent: {{AGENT_TOOL_AND_MODEL}}
- Backend: {{tmux | tmux-detached | herdr}}; pane: {{PANE_ID}}
- Host: {{LOCAL | REMOTE_HOST_AS_SHOWN_IN_THE_MARKER}}

## Goal

{{WHAT_THE_USER_WANTED_TO_FIND_OR_FIX}}

## Commands

| # | Command | Approval | Exit code | What it showed |
|---|---|---|---|---|
| 1 | `{{COMMAND}}` | {{AUTO_READ_ONLY | APPROVED | USER_TYPED}} | {{RC}} | {{ONE_LINE_FINDING}} |

## Changes Made

- {{COMMAND_AND_EFFECT | none}}

## Outcome

- Root cause or current state: {{SUMMARY}}
- Left to do: {{NEXT_STEPS | none}}
