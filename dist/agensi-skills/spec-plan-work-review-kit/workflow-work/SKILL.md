---
name: workflow-work
version: 1.0.0
description: Implements exactly one approved Task inside its write scope, respects the intent's Not items, runs every command acceptance criterion and related regression tests itself, and writes an attempt report with the real commands, exit codes, and key output as evidence. Stops with BLOCKED instead of guessing when the intent has open questions, conflicts with the Task, or needs a change outside the write scope. Never commits, never marks its own work done. Use when the user or workflow-guide asks an agent to work on a specific Task (for example "use workflow-work for task-003"), or to address review findings in a new attempt.
license: MIT
compatibility: Claude Code, Cursor, GitHub Copilot, Codex CLI, and any agent supporting SKILL.md in a Git repository
---

# Workflow Work (Worker)

Do one Task, prove it with evidence, and hand it to review. A reviewer will re-run your commands, so write down only what you actually ran.

## Inputs

- The Task file `.harness/tasks/<task>.yaml` (status `approved` or `changes_requested`, with every dependency `done`).
- The newest handover for the Task in `.harness/handovers/` written by a worker of this Task, if it is newer than the Task's last attempt report: resume from it as `safe-agent-handover` describes. A handover older than the Task's newest `revised:` history line is superseded: read it for the state of the work and the approaches already tried, but do not do its Next Single Action. The revised intent decides what comes next. Expected differences from the handover: the handover file itself, the Task file's `status` and `history`, and a newer `HEAD` if the coordinator made a plan or merge commit in this checkout since (your uncommitted changes must still be there).
- Its intent `.harness/intents/<task>-intent.md`: always read Not, Constraints, Invariants, and Open Questions.
- The relevant part of `.harness/SPEC.md`, and the files under `inputs`.
- For a new attempt: the latest review in `.harness/reviews/` and your previous attempt report. If the user declined `done`, their reason in the Task's newest `history` line is the change request.

## Procedure

1. **Check that you may start.**
   - Not ready: the status is not `approved` or `changes_requested`, a dependency is not `done`, or the checkout holds uncommitted changes of another Task (plan files, bookkeeping, and leftover build or test output do not count). Change no file; tell the user `Result: BLOCKED, Reason: ...` and stop.
   - Needs a user decision: the intent has an unanswered open question, or the intent and Task contradict each other. Write an attempt report with `Result: BLOCKED, Reason: ...`, set `status: blocked` with a `history` line pointing to it, and stop.
2. **Set `status: in_progress`** and add a `history` line (time, status, you, attempt number). Note the Task's base commit for the report: copy it from the previous attempt report if there is one; otherwise, when you resume a stopped attempt, take it from the handover (the base commit it names, or else its `HEAD`); otherwise run `git rev-parse --short HEAD` before you change anything. The reviewer reviews your uncommitted changes (base `HEAD`); the base commit and the list of your commits matter only if the user has you commit. When resuming from a handover that is not superseded, do its Next Single Action now, before anything else. The attempt number is counted as in step 6, so a resumed attempt reuses the number of a stopped attempt that wrote no report.
3. **Address the previous round first** if there is one: every change request in the latest review, or the user's reason for declining `done`. Do not repeat an approach that already failed.
4. **Change only paths inside `write_scope`.** Besides the write scope you may change only this Task's records: its Task file (`status` and `history`), your attempt report, a handover file if you must stop, and records of companion skills named after the Task (`.harness/exchanges/<task>-*`, `.harness/terminal/<task>-session-*`). If the work needs a change elsewhere, stop: write a BLOCKED report and set `status: blocked`. Never touch what the intent's Not section excludes, even inside the write scope.
5. **Run every `type: command` criterion yourself**, plus the related regression tests. When one fails, fix the cause and run it again. For `manual-review` criteria, do the check and record what you observed.
6. **Write the attempt report** to `.harness/reports/<task>-attempt-<N>.md` from `templates/attempt-report-template.md`, where `N` is the highest existing attempt number for the Task plus one (a stopped attempt without a report does not count). List every criterion ID. Replace secrets, tokens, and personal data in output with `***REDACTED***`.
7. **Set `status: submitted`** and add a `history` line pointing to the report. Do not commit unless the user asks (the coordinator commits after `done`), and do not mark the Task accepted or done: review and the user decide that.

## When to Stop

- You meet a question the intent does not answer and you cannot settle it safely yourself: write a BLOCKED attempt report naming the question, set `status: blocked` with a `history` line, and stop. The answer comes back through a revised intent.
- The same check fails three times for the same reason with no new approach left, or you are near a usage or context limit: set `status: blocked` with a `history` line first (the handover skill writes only its own file), then use `safe-agent-handover` and end with its Result line. If you made commits for this Task at the user's request, name them and the Task's base commit in the handover. The user decides how the Task continues.
- A command would deploy, delete data, or write to an external system: ask the user first.

End with: `Result: SUCCESS, Submitted for review (report: <path>)` or `Result: BLOCKED, Reason: <why>`.

## Files in This Skill

- `templates/attempt-report-template.md`: the attempt report with the evidence table.
