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
| `draft` | planned, not approved | planner | `workflow-plan` writes the Task |
| `approved` | ready to start once dependencies are `done` | coordinator | only after the user approves the plan; record `plan_approval` |
| `in_progress` | a worker is on it | worker | at the start of an attempt |
| `submitted` | attempt report written, every command criterion run | worker | at the end of a successful attempt |
| `changes_requested` | the review asked for changes | coordinator | after reading a CHANGES_REQUESTED review |
| `accepted` | the review approved it | coordinator | after reading an APPROVED review |
| `done` | the user confirmed completion | coordinator | only when the user says so; record `completion` |
| `blocked` | cannot continue | worker or coordinator | BLOCKED report or handover |

Every change appends one line to the Task's `history`: time, new status, who, and a short note (report, review, or handover path). Never edit earlier history lines. If a Task's acceptance criteria change after plan approval, set it back to `draft` and ask for approval again.

## Procedure: Where Are We?

Read the files, then take the first step that applies:

1. No `.harness/SPEC.md`, or its approval says `draft`: run `workflow-spec`.
2. SPEC approved, but the current milestone has no approved Tasks: run `workflow-plan`.
3. A Task is `submitted`: have it reviewed with `intent-driven-code-review`, giving the reviewer the intent and the latest attempt report as the author's claims. Prefer a different vendor than the worker; with `cross-agent-relay` installed, that review can be delegated read-only. Then set `accepted` or `changes_requested` from the verdict.
4. A Task is `changes_requested`: hand it back to its worker with the review path (`workflow-work` makes a new attempt).
5. A Task is `approved` and all its dependencies are `done`: start it with its assigned worker (`workflow-work`). Tasks with no dependency between them and non-overlapping `write_scope` can run at the same time in separate sessions or Git worktrees.
6. A Task is `accepted`: show the user the review verdict and evidence and ask whether to mark it `done`.
7. Every Task of the milestone is `done`: report it and ask the user to close the milestone; then return to step 2 for the next one.
8. A Task is `blocked`, or an agent is out of quota or context: use `safe-agent-handover`, then ask the user who continues.

Report where things stand in one short table (Task, status, worker, reviewer, next step) before acting, and stop at every user decision.

## Assigning Agents

- Name the worker and the reviewer in each Task (tool and vendor, for example "Codex CLI (OpenAI)"). The workflow works with one agent, but a reviewer from a different vendor catches more; with one vendor, use a different model or at least a fresh session.
- The user starts each agent in the project (another terminal, IDE window, or session) and tells it which skill and Task to run, for example: "Use workflow-work for task-003."
- `shared-terminal`, if installed, lets you watch an agent's commands in a pane.

## Files in This Skill

- `templates/AGENTS-template.md`: project instructions for every agent that joins the project.

End with: `Result: SUCCESS, Next: <step>` or `Result: BLOCKED, Reason: <why>`.
