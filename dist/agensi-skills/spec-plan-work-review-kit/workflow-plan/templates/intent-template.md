# Intent: {{TASK_ID}}

<!-- The single source of truth for what this task is meant to do, and not do.
     Agree on it before implementation starts. If the scope changes, update this
     file and agree on it again (Git keeps the history).
     Save it as .harness/intents/{{TASK_ID}}-intent.md
     Based on the intent template of intent-driven-code-review, plus Model Tier
     Rationale and the standing records line; keep the two aligned. -->

- Task ID: {{TASK_ID}}
- Created: {{DATE}}
- Author agent: {{AUTHOR_AGENT}}
  <!-- Tool, vendor, and model of whoever will implement it, e.g.
       "Codex CLI (OpenAI, <model>)", "Claude Code (Anthropic, <model>)", or "human".
       The reviewer uses this for review independence, but still checks the actual
       author (commit trailers, the author's report). -->

## Why

[Why this task is needed now. Cite the spec, issue, or user decision it comes from.]

## What

[Summary of the deliverable. It should map one-to-one to the Write Scope.]

## Write Scope

[Files and directories this task may change. Everything else is out of bounds.
 Must match `write_scope` in the Task file.]

- `{{PATH}}`

Always allowed in addition, as this Task's own records: `.harness/tasks/{{TASK_ID}}.yaml` (`status`, `history`, `plan_approval`, `completion`, and `worker` or `reviewer` when the user reassigns), `.harness/reports/{{TASK_ID}}-attempt-*.md`, `.harness/reviews/{{TASK_ID}}-review-*.md`, `.harness/handovers/{{TASK_ID}}-handover-*.md`, `.harness/exchanges/{{TASK_ID}}-*`, `.harness/terminal/{{TASK_ID}}-session-*`. Changes to `.harness/BACKLOG.md` and `.harness/MILESTONES.md` are workflow bookkeeping and are ignored in review.

## Not

[What this task deliberately does not do: decided exclusions, not "didn't get to it".
 Items can be files, behaviors, or rules. The reviewer rejects the change immediately
 if any of them is violated.]

- {{EXCLUSION}}

## Acceptance Criteria

| ID | Type | Check | Expected |
|---|---|---|---|
| AC-001 | command | `{{COMMAND}}` | exit 0 |
| AC-002 | manual | {{HOW_TO_CHECK}} | {{EXPECTED_OBSERVATION}} |

<!-- command: the reviewer re-runs it. manual (`manual-review` in the Task file): the reviewer checks it as described.
     Must match `acceptance_criteria` in the Task file. -->

## Constraints

[Policies and rules that apply to this task. Link to them (an AGENTS.md section, an ADR,
 a style guide) instead of copying them.]

## Invariants

[Properties that must hold before and after the change.
 Examples: "Public API signatures stay the same." "Missing values are never filled with 0."]

## Open Questions / Decision Gates

- [ ] {{QUESTION}} (when resolved, link the decision: issue comment, ADR, or PR thread)

> Do not start implementation until every box is checked.
> Do not repeat these gates in the Acceptance Criteria; they are managed only here.

## Verification Intent

[Why the acceptance criteria are enough to prove the change works.
 The reviewer checks the actual criteria against this.]

## Model Tier Rationale

[Why the worker and reviewer tiers fit this Task: mechanical change, ordinary implementation, or design and security judgment. If worker and reviewer come from the same vendor, say which different models they use.]
