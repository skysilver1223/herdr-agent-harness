---
name: workflow-guide
version: 1.0.0
description: Coordinates a file-driven, multi-agent development workflow without any CLI or runtime. Reads the project's .harness files to tell where the work stands and which step comes next (spec, plan, work, review, handover), keeps each Task's status and history in its YAML file, and stops for the user only at real decision points (SPEC approval, plan approval, Task completion). Uses the companion skills workflow-spec, workflow-plan, workflow-work, intent-driven-code-review, and safe-agent-handover. Use when the user asks to start or continue a project with this workflow, asks what to do next or where the project stands, or wants one agent to implement and another to review with evidence.
license: MIT
compatibility: Claude Code, Cursor, GitHub Copilot, Codex CLI, and any agent supporting SKILL.md in a Git repository
---

# Workflow Guide

A small, strict development workflow that runs on files: an approved SPEC, a plan of small Task contracts, one worker per Task, evidence for every acceptance criterion, and an independent review before anything counts as done. No CLI, daemon, or multiplexer: any agent that can read and write files in a Git repository can take part, and different agents (or vendors) can take different roles.

## Roles and Skills

| Step | Skill | Writes | Who |
|---|---|---|---|
| Spec | `workflow-spec` | `.harness/SPEC.md`, `.harness/references/inventory.md` | interviewer agent |
| Plan | `workflow-plan` | `.harness/MILESTONES.md`, `.harness/BACKLOG.md`, `.harness/tasks/`, `.harness/intents/` | planner agent |
| Work | `workflow-work` | the Task's `write_scope` and one attempt report | one worker agent per Task |
| Review | `intent-driven-code-review` | one review file | a different agent, ideally another vendor |
| Exception | `safe-agent-handover` | one handover file | whoever has to stop |
| Coordinate | this skill | Task `status` and `history` | the agent the user talks to |

## Ground Rules

- **No implementation without an approved SPEC and an approved plan.** One Task = one purpose = one worker.
- **Only evidence counts.** A Task is accepted on its attempt report plus an independent review that re-runs the acceptance criteria, never on a claim alone.
- **Never guess a user decision.** SPEC approval, plan approval, Task completion, and lowering review independence happen only when the user says so; record their words, who, and when.
- **New requests go to the backlog.** Write them to `.harness/BACKLOG.md` instead of starting work.
- **Secrets stay out** of prompts, files, and outputs. Deploying, deleting, and writing to external systems need the user's approval.
- **Do not change a Task's model or agent mid-attempt.** Assignments live in the Task file.

## Where Things Live

| File | Purpose | Template |
|---|---|---|
| `.harness/SPEC.md` | goal, existing material, constraints, requirements, acceptance criteria, exclusions, approval | `workflow-spec/templates/spec-template.md` |
| `.harness/references/inventory.md` | existing material with trust level and reuse decision | `workflow-spec/templates/inventory-template.md` |
| `.harness/MILESTONES.md` | planned milestones only | `workflow-plan/templates/milestones-template.md` |
| `.harness/BACKLOG.md` | requests not planned yet | `workflow-plan/templates/backlog-template.md` |
| `.harness/tasks/<task>.yaml` | Task contract, status, history | `workflow-plan/templates/task-template.yaml` |
| `.harness/intents/<task>-intent.md` | why, what, Not, constraints, invariants | `workflow-plan/templates/intent-template.md` |
| `.harness/reports/<task>-attempt-<N>.md` | worker's evidence | `workflow-work/templates/attempt-report-template.md` |
| `.harness/reviews/<task>-review-<N>.md` | review verdict | from `intent-driven-code-review` |
| `.harness/handovers/<task>-handover-<N>.md` | stop and resume | from `safe-agent-handover` |

To set up a new project, copy `templates/AGENTS-template.md` from this skill to `AGENTS.md` (or add it to `CLAUDE.md`) and fill it in.

## Task Status

| Status | Meaning | Set by | When |
|---|---|---|---|
| `draft` | planned, not approved | planner | `workflow-plan` writes the Task, or its acceptance criteria change after approval |
| `approved` | ready to start once dependencies are `done` | `workflow-plan` step 9 | only when the user approves the plan; record `plan_approval` |
| `in_progress` | a worker is on it | worker | at the start of an attempt |
| `submitted` | attempt report written, every command criterion run | worker | at the end of a successful attempt |
| `changes_requested` | the review asked for changes | coordinator | after a CHANGES_REQUESTED review, or when the user declines `done` |
| `accepted` | the review approved it | coordinator | after an APPROVED review |
| `done` | the user confirmed completion | coordinator | only when the user says so; record `completion` |
| `blocked` | cannot continue | worker, or coordinator if the worker stopped without setting it | BLOCKED report or handover |

Every change appends one line to the Task's `history`: time, new status, who, and a short note (report, review, or handover path). Never edit earlier history lines. If a Task's acceptance criteria change after plan approval, set it back to `draft` and ask for approval again.

**Leaving `blocked`.** Only the user decides how a blocked Task continues: answer the open question, change the plan, or name another worker. Record their words in `history`, then set `approved` (the worker starts again, resuming from the newest handover if there is one) or `draft` (`workflow-plan` revises the Task and asks for approval again).

## Checkouts, Records, and Commits

- **One Task per checkout at a time.** Start a Task only when no other Task has uncommitted changes in that checkout. Run Tasks in parallel only in separate Git worktrees, one per Task (`git worktree add ../<task> -b <task>`).
- **A Task's own records may change besides its `write_scope`:** its Task file (`status` and `history` only), `.harness/reports/<task>-attempt-*.md`, `.harness/reviews/<task>-review-*.md`, and `.harness/handovers/<task>-handover-*.md`. The intent template lists them, so a reviewer does not count them as scope violations.
- **Review range:** from the base commit recorded in the attempt report to the working tree.
- **Commit after `done`**, with the user's agreement: the Task's changed files and records in one commit, by the coordinator or the user. Add the commit to the last `history` line. Agents never commit before that unless the user asks.

## Procedure: Where Are We?

Read the files, then take the first step that applies:

1. No `.harness/SPEC.md`, or its approval says `draft`: run `workflow-spec`.
2. SPEC approved and no milestone is open (none planned yet, or the last one is closed): run `workflow-plan` for the next milestone.
3. Tasks of the open milestone are `draft`: show the plan table and ask for approval with `workflow-plan` steps 8 and 9. Do not plan again.
4. A Task is `blocked`, or `in_progress` while its worker has stopped (a BLOCKED report or a handover newer than its last `history` line): set `blocked` if needed, show the user the reason and the handover's Next Single Action, and ask how to continue (see Leaving `blocked`).
5. A Task is `submitted`: have it reviewed with `intent-driven-code-review`. Give the reviewer the intent, the latest attempt report as the author's claims, and the range from the report's base commit to the working tree. Prefer a different vendor than the worker; with `cross-agent-relay` installed, that review can be delegated read-only. Then set `accepted` or `changes_requested` from the verdict.
6. A Task is `changes_requested`: hand it back to its worker with the review path (`workflow-work` makes a new attempt).
7. A Task is `approved`, all its dependencies are `done`, and no other Task has uncommitted changes in its checkout: start it with its assigned worker (`workflow-work`).
8. A Task is `accepted`: if `plan_approval.commit` is set, confirm the acceptance criteria did not change since then (`git diff <commit> -- .harness/tasks/<task>.yaml`). Show the user the verdict and evidence and ask whether to mark it `done`. If yes, set `done`, record `completion`, and offer to commit. If no, record the user's reason, set `changes_requested`, and hand it back with that reason as the change request.
9. Every Task of the milestone is `done`: report it and ask the user to close the milestone. When they do, fill its "Closed" column in `MILESTONES.md` (who, date), then return to step 2.
10. Otherwise, Tasks are `in_progress` with their workers active: report and wait.

An agent that runs out of quota or context sets its Task to `blocked` and uses `safe-agent-handover`; continue with step 4. Report where things stand in one short table (Task, status, worker, reviewer, next step) before acting, and stop at every user decision.

## Assigning Agents

- Name the worker and the reviewer in each Task (tool and vendor, for example "Codex CLI (OpenAI)"). The workflow works with one agent, but a reviewer from a different vendor catches more. With only one vendor, assign a different model, or at least a fresh session, and say so in the intent.
- The user starts each agent in the project (another terminal, IDE window, or session) and tells it which skill and Task to run, for example: "Use workflow-work for task-003."
- `shared-terminal`, if installed, lets you watch an agent's commands in a pane.

## Files in This Skill

- `templates/AGENTS-template.md`: project instructions for every agent that joins the project.

End with: `Result: SUCCESS, Next: <step>` or `Result: BLOCKED, Reason: <why>`.
