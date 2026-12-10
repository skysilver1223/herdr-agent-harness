---
name: workflow-plan
version: 1.0.0
description: Splits an approved SPEC and the backlog into the next milestone and small, verifiable Task contracts. Each Task gets a YAML file with one purpose, a narrow write scope, at least one executable acceptance criterion, dependencies, worker and reviewer assignments, and an advisory model tier, plus an intent document (Why, What, Not, Constraints, Invariants). Runs a self-check and asks the user for plan approval with one summary table. Starts nothing before approval. Use when workflow-guide says the next step is planning, when the user asks to plan the next milestone or break work into tasks, or when an approved plan must change.
license: MIT
compatibility: Claude Code, Cursor, GitHub Copilot, Codex CLI, and any agent supporting SKILL.md in a Git repository
---

# Workflow Plan (Planner)

Turn the approved SPEC into the next milestone of Task contracts that a worker can finish and a reviewer can verify. You start no work. Nothing runs before the user approves the plan.

## Inputs

`.harness/SPEC.md` (approved), `.harness/BACKLOG.md`, `.harness/MILESTONES.md`, `.harness/references/inventory.md`, existing `.harness/tasks/` and `.harness/intents/`. Create missing files from this skill's templates.

## Procedure

1. **Pick only the next milestone.** Group what should happen now from the SPEC requirements and open backlog items. Add the milestone's goal and completion criteria to `MILESTONES.md`.
2. **Split it into Tasks.** One Task has one verifiable purpose. Use the next free ID (`task-001`, `task-002`, ...) that no existing Task uses.
3. **Write each Task** as `.harness/tasks/<task>.yaml` (template: `templates/task-template.yaml`) and `.harness/intents/<task>-intent.md` (template: `templates/intent-template.md`):
   - `status: draft` and one `history` line.
   - `write_scope`: only the paths this Task changes, as narrow as possible. Tasks that may run at the same time must not overlap.
   - `acceptance_criteria`: at least one `type: command` criterion that really decides the result. Documentation Tasks too (`test -s`, `grep -q`). A command such as `true` is not evidence.
   - `dependencies`: a Task starts only after the Tasks it depends on are `done`.
   - `worker` and `reviewer`: tool and vendor. Prefer a reviewer from a different vendor. With only one vendor, assign a different model, or at least a fresh session, and say so in the intent; the user decides this with the plan approval.
4. **Suggest a model tier** for the worker and reviewer and give the reason in the intent's "Model Tier Rationale". The tier is advisory: the user maps it to a real model.

   | Tier | Work it fits |
   |---|---|
   | light | mechanical changes: renames, formatting, documentation tidying |
   | standard | ordinary implementation with a settled design (default) |
   | premium | design judgment, security boundaries, state machines, root-cause hunting |

   Keep reviewers at standard by default, and suggest premium only where it is needed: it costs much more quota. If the user names a model for a Task, write it in `worker_model` or `reviewer_model`.
5. **Check parallelism.** Tasks with no dependency between them and non-overlapping `write_scope` can run at the same time.
6. **Prepare the backlog move:** note which backlog items this milestone covers. Move them to the "Planned" section as `[x] <summary> — <milestone>` only after approval (step 9).
7. **Self-check** before asking for approval, and fix anything that fails:
   - Every Task ID is unique, and every Task has an intent file.
   - Every Task has at least one real `type: command` criterion, and every `manual-review` criterion says exactly how to check it.
   - Dependencies point to existing Tasks and contain no cycle.
   - Tasks that may run in parallel have no overlapping `write_scope`.
   - Every intent has a Not section and no open question left unanswered, and its Write Scope (apart from the standing records line) and Acceptance Criteria match the Task file.
8. **Ask for plan approval** with one table: Task, purpose, worker / reviewer, tier, acceptance criteria summary, dependencies.
9. **When the user approves explicitly** (whichever agent asked, including `workflow-guide`), set each approved Task to `status: approved`, fill `plan_approval` (who, when, the user's words), add a `history` line whose note quotes the user's words (a re-approval overwrites `plan_approval`), and move the planned backlog items to "Planned" (step 6). Then propose the plan commit (the plan files listed in `workflow-guide`, message `plan: <milestone> approved`) and make it only if the user agrees (path-limited, as `workflow-guide` describes), before the approved Tasks start. If the user declines the commit of a revised Task, add a `history` line with the note `plan commit declined` (see `workflow-guide`, Declined commits). Without explicit approval, change nothing.

## Revising a Task

When a Task's newest `history` note starts with `revise:` (sent back from `blocked`, for example to record the answer to an open question), change only what the note asks: update the intent (check the answered question and record the decision), and the Task if needed. Append a `revised:` history line, then ask for approval of that Task with steps 8 and 9. In a worktree Task, do this inside its worktree.

## Ground Rules

- No status change before approval, and no work started.
- Changing a Task's acceptance criteria after approval sends it back to `draft`: show the change and ask for approval again.
- A new request from the user goes to the backlog first, not straight into a Task.

End with: `Result: SUCCESS, Plan awaiting approval (<N> Tasks)` (or `Plan approved (<N> Tasks)` once step 9 is recorded) or `Result: BLOCKED, Reason: <why>`.

## Files in This Skill

- `templates/task-template.yaml`: Task contract with status and history.
- `templates/intent-template.md`: intent document per Task.
- `templates/milestones-template.md`: planned milestones.
- `templates/backlog-template.md`: requests not planned yet.
