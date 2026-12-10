# Spec-Plan-Work-Review Kit

**A file-driven development workflow for AI coding agents: an approved SPEC, small Task contracts with executable acceptance criteria, one worker per Task, evidence for every criterion, and an independent review before anything counts as done. No CLI, no daemon: just skills and Markdown/YAML files in your repository.**

## The Problem It Solves

AI agents are fast, but left alone they drift: they start coding before the goal is clear, change files nobody asked about, and report "all tests pass" without proof. Using several agents makes it worse, because nobody owns the state of the work. This kit gives every agent the same small set of rules and files:

- **Spec first.** The interviewer investigates what already exists, asks two to four questions at a time, and writes a SPEC in which every acceptance criterion has an executable check. Only you approve it.
- **Plan in contracts.** The planner splits the next milestone into Tasks with one purpose, a narrow write scope, at least one real command criterion, dependencies, and worker and reviewer assignments. Nothing starts before you approve the plan.
- **Work with evidence.** The worker changes only its write scope, runs every criterion itself, and writes an attempt report with the actual commands, exit codes, and output.
- **Review independently.** A different agent, ideally from another vendor, reviews against the intent and re-runs the criteria (`intent-driven-code-review`).
- **State you can read.** Each Task's status and history live in its YAML file. Only your explicit words move a Task to approved or done, and they are recorded.
- **Stop safely.** When an agent hits a limit, `safe-agent-handover` leaves a file the next agent can resume from.

## The Flow

```text
workflow-spec ──> SPEC approved by you
      │
workflow-plan ──> Tasks (draft) ──> plan approved by you ──> approved ──> plan commit (with your OK)
      │
workflow-work ──> in_progress ──> submitted (attempt report with evidence)
      │
intent-driven-code-review ──> APPROVED ──> accepted ──> done (confirmed by you) ──> commit (with your OK)
                         └──> CHANGES_REQUESTED ──> changes_requested ──> next attempt
accepted ──> you decline done (with a reason) ──> changes_requested ──> next attempt
blocked (BLOCKED report or handover) ──> you decide ──> approved (resume) or draft (re-plan)
safe-agent-handover: when a worker must stop at a limit or after repeated failures
workflow-guide: tells you where things stand and what comes next
```

## What's Inside

```text
spec-plan-work-review-kit/
├── workflow-guide/   SKILL.md, templates/AGENTS-template.md       # coordination, statuses, next step
├── workflow-spec/    SKILL.md, templates/spec-template.md,        # investigate, interview, SPEC
│                     templates/inventory-template.md
├── workflow-plan/    SKILL.md, templates/task-template.yaml,      # milestone and Task contracts
│                     templates/intent-template.md, templates/milestones-template.md,
│                     templates/backlog-template.md
├── workflow-work/    SKILL.md, templates/attempt-report-template.md  # one Task with evidence
├── README.md
└── LICENSE
```

Each `workflow-*` folder also carries its own `LICENSE`.

Review and handover come from two companion skills in the same collection: `intent-driven-code-review` and `safe-agent-handover`. Install all six.

## Requirements

- A coding agent that can read and write files and run shell commands in a Git repository (Claude Code, Codex CLI, GitHub Copilot, Cursor/Grok Build, or similar). Not designed for chat-only apps.
- Optional: a second agent from another vendor for reviews.

## Install

Copy the four `workflow-*` folders and the two companion skills into your agent's skills directory.

| Agent | Project-level location | Personal location |
|---|---|---|
| Claude Code | `.claude/skills/` | `~/.claude/skills/` |
| Cursor desktop app (now Grok Build) | `.cursor/skills/` | `~/.cursor/skills/` |
| Grok Build terminal (formerly Cursor CLI) | `.grok/skills/` | `~/.grok/skills/` or `~/.agents/skills/` |
| GitHub Copilot | `.github/skills/` (also reads `.agents/skills/` and `.claude/skills/`) | `~/.copilot/skills/` or `~/.agents/skills/` |
| Codex CLI and other agents | `.agents/skills/` | `~/.agents/skills/` |

Run these from your project root. They assume `spec-plan-work-review-kit/`, `intent-driven-code-review/`, and `safe-agent-handover/` are in the current directory. The kit's own ZIP does not contain the two companion skills. From a clone or the full pack, put its path in front of each source.

```bash
# Claude Code, project-level
mkdir -p .claude/skills
cp -r spec-plan-work-review-kit/workflow-* .claude/skills/
cp -r intent-driven-code-review safe-agent-handover .claude/skills/
# Project instructions for every agent
[ -e AGENTS.md ] || cp .claude/skills/workflow-guide/templates/AGENTS-template.md AGENTS.md   # merge by hand if it exists
# Commit the setup so reviews do not see it as part of a Task (or let the first plan commit include it).
# The path-limited commit leaves anything else you have staged out of it. Use your agent's skills folder,
# for example .agents/skills instead of .claude/skills. If they exist, add these paths to both commands:
# .harness/policies .harness/agents.yaml .gitignore
git add AGENTS.md .claude/skills && git commit -m "chore: add workflow kit" -- AGENTS.md .claude/skills
# Installed as the Claude Code plugin instead? Skip the copies and ask your agent:
#   "Set up this project for the spec-plan-work-review workflow."
# workflow-guide copies AGENTS-template.md from its own folder and proposes committing AGENTS.md
```

## Trigger Prompts

```text
Use workflow-guide to check where this project stands and continue.
If it is new, start with workflow-spec. Stop only where my decision is needed.
```

```text
Plan the next milestone with workflow-plan. Codex reviews, Claude Code works.
```

```text
Use workflow-work for task-003. The latest review is in .harness/reviews/.
```

## Example Output

Plan approval request from `workflow-plan` for a (fictional) invoice export feature:

```text
Milestone milestone-002: CSV export for invoices (completion: export matches the sample
file byte for byte; existing PDF export unchanged)

| Task     | Purpose                         | Worker / Reviewer            | Tier     | Acceptance criteria                                   | Depends on |
|----------|---------------------------------|------------------------------|----------|-------------------------------------------------------|------------|
| task-004 | CSV serializer for invoices     | Claude Code / Codex CLI      | standard | pytest tests/test_csv_export.py; diff vs sample file   | none       |
| task-005 | "Export CSV" endpoint           | Claude Code / Codex CLI      | standard | pytest tests/test_api_export.py -k csv                  | task-004   |
| task-006 | Escape formulas (=, +, -, @)    | Codex CLI / Claude Code      | premium  | pytest tests/test_csv_injection.py                      | task-004   |

task-006 is premium: it is a security boundary (spreadsheet formula injection).
task-005 and task-006 can run in parallel after task-004 (no overlapping write scope).

Result: SUCCESS, Plan awaiting approval (3 Tasks)
```

After the user wrote "Approved, go ahead", `.harness/tasks/task-004.yaml` read:

```yaml
status: approved
plan_approval:
  approved_by: user
  approved_at: '2026-12-09T15:40'
  user_words: 'Approved, go ahead'
history:
  - {at: '2026-12-09T15:12', status: draft, by: 'planner (Claude Code)', note: 'created'}
  - {at: '2026-12-09T15:40', status: approved, by: 'planner (Claude Code)', note: 'plan approved: "Approved, go ahead"'}
```

## Works Well With

- `cross-agent-relay`: delegates the review to another vendor's agent, read-only.
- `shared-terminal`: watch a worker's commands in a terminal pane.

## Origin

Originally built by skysilver1223 as part of [herdr-agent-harness](https://github.com/skysilver1223/herdr-agent-harness), where a command-line harness enforces this workflow. This kit keeps the contracts and rules and drops the runtime, so any agent can follow it with files alone.

## License

MIT. See [LICENSE](LICENSE).
