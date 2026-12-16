---
name: workflow-guide
version: 1.0.0
description: Coordinates a file-driven, multi-agent development workflow without any CLI or runtime. Reads the project's .harness files to tell where the work stands and which step comes next (spec, plan, work, review, handover), keeps each Task's status and history in its YAML file, and stops for the user only at real decision points (SPEC approval, plan approval, Task completion). Uses the companion skills workflow-spec, workflow-plan, workflow-work, intent-driven-code-review, and safe-agent-handover. Use when the user asks to set up, start, or continue a project with this workflow, asks what to do next or where the project stands, or wants one agent to implement and another to review with evidence.
license: MIT
compatibility: Claude Code, Cursor, GitHub Copilot, Codex CLI, and any agent supporting SKILL.md in a Git repository
---

# Workflow Guide

A small, strict development workflow that runs on files: an approved SPEC, a plan of small Task contracts, one worker per Task, evidence for every acceptance criterion, and an independent review before anything counts as done. No CLI, daemon, or multiplexer: any agent that can read and write files in a Git repository can take part, and different agents (or vendors) can take different roles.

## Roles and Skills

| Step | Skill | Writes | Who |
|---|---|---|---|
| Spec | `workflow-spec` | `.harness/SPEC.md`, `.harness/references/inventory.md` | interviewer agent |
| Plan | `workflow-plan` | `.harness/MILESTONES.md`, `.harness/BACKLOG.md`, `.harness/tasks/`, `.harness/intents/`, the plan commit (with the user's agreement) | planner agent |
| Work | `workflow-work` | the Task's `write_scope`, its `status` and `history`, and one attempt report | one worker agent per Task |
| Review | `intent-driven-code-review` | one review file | a different agent, ideally another vendor |
| Exception | `safe-agent-handover` | one handover file | a worker that has to stop (a reviewer starts over instead) |
| Coordinate | this skill | Task `status` and `history`, the `done` commit (with the user's agreement) | the agent the user talks to |

## Ground Rules

- **No implementation without an approved SPEC and an approved plan.** One Task = one purpose = one worker.
- **Only evidence counts.** A Task is accepted on its attempt report plus an independent review that re-runs the acceptance criteria, never on a claim alone. A criterion the review marks `Unverified` counts only if the review quotes the user's words accepting it.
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

**Setting up a project** (also when the skills came from a plugin, which leaves no copy in the project): copy `templates/AGENTS-template.md` from this skill's folder to `AGENTS.md` (or merge it into an existing `AGENTS.md` or `CLAUDE.md`), fill it in with the user (project name, goal, default worker and reviewer, review focus), and propose the setup commit of that file (`AGENTS.md`, or the `CLAUDE.md` you merged into), any skill folders copied into the project, and any project settings of the companion skills that are not committed yet (`.harness/policies/review-policy.yaml`, `.harness/agents.yaml`, and `.gitignore` if the setup changed it).

## Task Status

| Status | Meaning | Set by | When |
|---|---|---|---|
| `draft` | planned, not approved | planner; coordinator when the user sends a blocked Task back | `workflow-plan` writes the Task, its acceptance criteria change after approval, or the user wants a blocked Task re-planned |
| `approved` | ready to start once dependencies are `done` | `workflow-plan` step 9; coordinator when the user resumes a blocked Task | only on the user's explicit words: plan approval (record `plan_approval`) or the decision to resume |
| `in_progress` | a worker is on it | worker | at the start of an attempt |
| `submitted` | attempt report written, every command criterion run | worker | at the end of a successful attempt |
| `changes_requested` | the review asked for changes | coordinator | after a CHANGES_REQUESTED review, or when the user declines `done` |
| `accepted` | the review approved it | coordinator | after an APPROVED review |
| `done` | the user confirmed completion | coordinator | only when the user says so; record `completion` |
| `blocked` | cannot continue without a user decision | worker, or coordinator if the worker stopped without setting it | only from `approved`, `changes_requested`, or `in_progress`; BLOCKED report or handover |

Every change appends one line to the Task's `history`: time, new status, who, and a short note (report, review, or handover path). Never edit earlier history lines. If a Task's acceptance criteria change after plan approval, set it back to `draft` and ask for approval again.

**Leaving `blocked`.** Only the user decides how a blocked Task continues: change the plan, name another worker, or answer an open question. The coordinator records their words in `history` (and updates `worker` if the user names another worker), then sets either `approved` (the worker starts again, resuming from the newest handover a worker of this Task wrote) or `draft` with the note `revise: <what to change>`. An answer to an open question always goes through `draft` (`revise: record the answer to <question>`), because the intent must record it: `workflow-plan` revises the intent and asks for approval again.

## Commits, Records, and Worktrees

A Task's work stays uncommitted until the user confirms it `done`. Apart from the setup commit ("Setting up a project" above; proposed again when setup files that appeared later must reach a new worktree) and a closing commit after the last milestone (step 9), commits happen at exactly two points, each only with the user's agreement; agents commit at no other time unless the user asks.

| When | What | Made by | Message |
|---|---|---|---|
| right after plan approval, before the approved Tasks start | the plan files (`.harness/SPEC.md`, `references/`, `MILESTONES.md`, `BACKLOG.md`, and, added by name, the Task files and intents planned or revised in this step, and any Task file or intent of an earlier step that no commit contains yet (never the modified Task file of a Task that is open)), plus the setup files if they are not committed yet: `AGENTS.md` (or `CLAUDE.md`), the installed skill folders, `.harness/policies/`, `.harness/agents.yaml`, and `.gitignore` if the setup changed it | planner | `plan: <milestone> approved` |
| right after the user confirms a Task `done` | the Task's changed files and its records; in the main checkout also pending changes to `BACKLOG.md` and `MILESTONES.md`. For a worktree Task: commit in the worktree, then merge its branch (the user's agreement to the commit covers the merge; say so when you propose it). Bookkeeping changes in the main checkout wait for the next commit made there | coordinator | `<task>: <title> (done)` |

- **Commit only the listed paths.** For every commit in this table: `git add <paths>`, then `git commit -m "<message>" -- <paths>`. The path-limited form leaves anything else that is staged out of the commit; a plain `git commit` would take it. Name every changed path: for a renamed file both the old and the new path, and each deleted file. Leave paths that Git ignores out of the list and never use `git add -f`; with an ignored path in the list, `git add` stops with an error.
- **Never write a commit hash into a Task file.** Find a Task's plan commit from the root of the Task's own checkout with `git log -1 --format=%h --grep 'plan: <milestone> approved' -- .harness/tasks/<task>.yaml` (from a subfolder it prints nothing).
- **Records.** Besides its `write_scope`, a Task may change its own records: its Task file (`status`, `history`, `plan_approval`, `completion`, and `worker` or `reviewer` when the user reassigns), `.harness/reports/<task>-attempt-*.md`, `.harness/reviews/<task>-review-*.md`, `.harness/handovers/<task>-handover-*.md`, and records of companion skills named after the Task (`.harness/exchanges/<task>-*` from `cross-agent-relay`, `.harness/terminal/<task>-session-*` from `shared-terminal`). The `done` commit includes them; if the project ignores `.harness/exchanges/` in Git (exchange records hold prompts), they stay local; for a worktree Task, move them to the main checkout before the worktree is removed (see below). Changes to `.harness/BACKLOG.md` and `.harness/MILESTONES.md` are bookkeeping that any agent may make in the main checkout, never inside a worktree. The intent template lists all of these, so reviewers do not count them as scope violations.
- **Review range:** the Task's uncommitted changes in its checkout (base `HEAD`). Commits made since the Task started, such as merges and plan commits, belong to other work. If the user had the worker commit, review from the Task's base commit in the attempt report to `HEAD`, plus uncommitted changes, and leave out files that only other commits in that range changed (`git log --name-status <base>..HEAD` shows which commit changed what).
- **One Task per checkout at a time.** Start a Task only when its checkout holds no uncommitted changes from another Task; uncommitted plan files, bookkeeping, and leftover build or test output do not count.
- **Parallel Tasks** run in separate Git worktrees (`git worktree add ../<repo>-<task> -b <task>`, so worktrees of different projects in one parent folder do not collide), which need the plan commit. A worktree holds only committed files: before creating one, check the main checkout for uncommitted setup files and propose committing them (a project review policy that is not committed does not exist in the worktree). The coordinator creates a Task's worktree when it starts the Task (step 7, after its dependencies are merged). While the Task is open, the Task file inside its worktree is the live copy: read status there (`git worktree list` shows the paths), run the review and the drift check there, and revise and re-approve the Task there if it goes back to `draft`. After the `done` commit, merge the Task branch into the main branch, delete leftover build or test output, move the Task's ignored records (for example `.harness/exchanges/<task>-*`; `git status --short --ignored` shows which paths Git ignores) to the same path in the main checkout, and remove the worktree (`git worktree remove` deletes ignored files without asking; never `--force` without the user's agreement). Start Tasks that depend on it only after the merge.
- **Declined commits.** If the user declines the plan commit, there are no worktrees, Tasks run one at a time, the drift check is skipped (tell the user), and every reviewer gets the plan and setup files as files to ignore. A repository with no commit at all needs one before work starts: ask for an initial commit of the setup files. A setup file created or changed while Tasks are open (for example the relay registry, copied before a delegated review) goes to every reviewer as a file to ignore until a commit takes it: the next plan commit, or the setup commit proposed before a new worktree. If the user declines a `done` commit, add a `history` line with the note `done commit declined`, and propose it again before the next Task starts in that checkout, before a Task that depends on it starts anywhere, and before the milestone is closed; a worktree Task stays unmerged, and its worktree stays, until the commit is made. If the user declines the commit of a revised Task, the planner (or whoever proposed the commit) adds a `history` line with the note `plan commit declined`: its newest approval has no commit, so skip that Task's drift check and tell the user.

## Procedure: Where Are We?

Read the files. If neither `AGENTS.md` nor `CLAUDE.md` has a section for this workflow, first offer to set the project up (see above); if the user declines, go on and do not offer again in this session. Then take the first step that applies:

1. No `.harness/SPEC.md`, or one whose approval says `draft`: run `workflow-spec`.
2. SPEC approved and no milestone is open (none planned yet, or the last one is closed): run `workflow-plan` for the next milestone.
3. Tasks of the open milestone are `draft`: if a Task's newest `history` note starts with `revise:`, run `workflow-plan` to revise that Task first (the planner then appends a `revised:` line). Then show the plan table and ask for approval with `workflow-plan` steps 8 and 9; do not plan the rest again. After approval, propose the plan commit.
4. A Task is `blocked`, or `in_progress` while its worker has stopped (a BLOCKED report or a handover newer than its last `history` line): set `blocked` if needed, show the user the reason and the handover's Next Single Action, and ask how to continue (see Leaving `blocked`).
5. A Task is `submitted`: have it reviewed with `intent-driven-code-review`. Give the reviewer the intent, the latest attempt report as the author's claims, and the review range (the Task's uncommitted changes in its checkout; see above). Prefer a different vendor than the worker; with `cross-agent-relay` installed, that review can be delegated read-only. Then set `accepted` or `changes_requested` from the verdict.
6. A Task is `changes_requested`: hand it back to its worker with the review path (`workflow-work` makes a new attempt).
7. A Task is `approved`, all its dependencies are `done` (and merged, for worktree Tasks), and its checkout has no uncommitted changes from another Task: start it with its assigned worker (`workflow-work`).
8. A Task is `accepted`: in the Task's own checkout, confirm its acceptance criteria did not change since plan approval (compare the `acceptance_criteria` section of `git show <plan commit>:.harness/tasks/<task>.yaml` with the current file, using the Task's plan commit as found above; skip the check and tell the user if the lookup prints nothing or the Task's newest approval is followed by a `plan commit declined` line). Show the user the verdict and evidence, including any `Unverified` criterion, and ask whether to mark it `done`. If yes, set `done`, record `completion`, and propose the `done` commit. If no, record the user's reason, set `changes_requested`, and hand it back with that reason as the change request.
9. Every Task of the milestone is `done`, its `done` commit is made, and worktree Tasks are merged: report it and ask the user to close the milestone. When they do, fill its "Closed" column in `MILESTONES.md` (who, date), then return to step 2. The next plan commit takes that edit; if no milestone follows, propose a closing commit of the pending `MILESTONES.md` and `BACKLOG.md` changes (`<milestone>: closed`).
10. Otherwise, Tasks are `in_progress` with their workers active: report and wait.

A worker that runs out of quota or context sets its Task to `blocked` and uses `safe-agent-handover`; continue with step 4. A reviewer that must stop tells the user and writes no handover named after the Task (a worker would resume from it); for reviewers this rule replaces the handover skill's "never stop silently". Start a new review instead. Report where things stand in one short table (Task, status, worker, reviewer, next step) before acting, and stop at every user decision.

## Assigning Agents

- Name the worker and the reviewer in each Task (tool and vendor, for example "Codex CLI (OpenAI)"). The workflow works with one agent, but a reviewer from a different vendor catches more. With only one vendor, assign a different model, or at least a fresh session, and say so in the intent; lowering review independence is the user's decision, made with the plan approval.
- The user starts each agent in the project (another terminal, IDE window, or session) and tells it which skill and Task to run, for example: "Use workflow-work for task-003."
- `shared-terminal`, if installed, lets you watch an agent's commands in a pane.

## Files in This Skill

- `templates/AGENTS-template.md`: project instructions for every agent that joins the project.

End with: `Result: SUCCESS, Next: <step>` or `Result: BLOCKED, Reason: <why>`.
