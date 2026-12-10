# Agent Instructions: {{PROJECT_NAME}}

This project uses a file-driven workflow (spec, plan, work, review). Several agents may work here, each in its own role. Work counts only with evidence and an independent review.

- Goal: {{ONE_SENTENCE_GOAL}}
- Default assignment: worker = {{TOOL_AND_VENDOR}}, reviewer = {{TOOL_AND_VENDOR, ideally another vendor}}
- Review focus for this project: {{FOR_EXAMPLE_SECURITY_OR_PERFORMANCE_OR_NONE}}

## Roles and Skills

| Role | Skill | Writes |
|---|---|---|
| Interviewer | workflow-spec | `.harness/SPEC.md`, `.harness/references/` |
| Planner | workflow-plan | `.harness/MILESTONES.md`, `.harness/BACKLOG.md`, `.harness/tasks/`, `.harness/intents/`, the plan commit (with the user's agreement) |
| Coordinator | workflow-guide | Task `status` and `history`, the `done` commit (with the user's agreement) |
| Worker | workflow-work | the Task's `write_scope`, its `status` and `history`, and one attempt report |
| Reviewer | intent-driven-code-review | one review file |
| A worker who must stop | safe-agent-handover | `.harness/handovers/` (a reviewer who must stop starts over instead) |

## Rules

- No implementation without an approved SPEC and an approved plan. One Task = one purpose = one worker.
- A Task counts as finished only with an attempt report whose every command criterion was run, an independent review that re-ran them (or quotes the user's acceptance of one it could not re-run), and the user's confirmation.
- Workers and reviewers do not make user decisions: SPEC approval, plan approval, completion, and lowering review independence belong to the user.
- Do not switch your model in the middle of a Task. Assignments live in the Task file.
- One Task per checkout at a time; parallel Tasks use separate Git worktrees.
- Commits only with the user's agreement: the setup commit, the plan commit after plan approval, one commit per Task after the user confirms it done, and a closing commit of the bookkeeping files after the last milestone. No other commits unless the user asks.
- Never edit earlier `history` lines, reports, or reviews; add new ones.
- Keep secrets out of prompts, files, and outputs. Deploying, deleting, and writing to external systems need the user's approval.
- New requests from the user go to `.harness/BACKLOG.md` first, in the main checkout (never inside a worktree).

## Start

Ask the coordinating agent:

```text
Use workflow-guide to check where this project stands and continue.
If it is new, start with workflow-spec. Stop only where my decision is needed.
```
