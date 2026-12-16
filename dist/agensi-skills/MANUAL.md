# Agent Workflow Skills: User Manual

Version 1.0.4

This manual covers all eight skills in this collection: what each one does, how to install it for your agent, how to use it, which files it writes, and what to do when something goes wrong. It is based only on the skill files themselves (each `SKILL.md`, the templates, the review policy, and the agent registry). If this manual and a `SKILL.md` ever seem to disagree, the `SKILL.md` is what your agent follows.

## Contents

1. [What this is](#1-what-this-is)
2. [Requirements and compatibility](#2-requirements-and-compatibility)
3. [Installation](#3-installation)
4. [Quick start](#4-quick-start)
5. [Skill reference](#5-skill-reference)
   - [5.1 intent-driven-code-review](#51-intent-driven-code-review)
   - [5.2 safe-agent-handover](#52-safe-agent-handover)
   - [5.3 cross-agent-relay](#53-cross-agent-relay)
   - [5.4 shared-terminal](#54-shared-terminal)
   - [5.5 The spec-plan-work-review kit](#55-the-spec-plan-work-review-kit)
6. [The `.harness/` folder](#6-the-harness-folder)
7. [Safety model](#7-safety-model)
8. [FAQ and troubleshooting](#8-faq-and-troubleshooting)
9. [Version, origin, and license](#9-version-origin-and-license)

---

## 1. What this is

Eight skills for getting reliable work out of AI coding agents, alone or several at once: four standalone skills and a four-skill workflow kit. A skill is a folder with a `SKILL.md` that your agent reads and follows, plus templates. There is no runtime: no CLI, no daemon, no API keys of their own. All state lives in Markdown and YAML files in your repository, mostly under `.harness/`.

| Skill | The problem it solves | What you get |
|---|---|---|
| `intent-driven-code-review` | Agents report "all tests pass" when they don't, or quietly change things outside the task. Generic review prompts never see what the change was supposed to do. | A read-only review against the change's written intent (including what it must *not* do), a fresh re-run of the claimed checks, 7 review axes, and a numbered review file with `APPROVED` or `CHANGES_REQUESTED`. |
| `safe-agent-handover` | Sessions stop at the worst moment (usage limit, full context, a test that keeps failing, a crash) and leave a half-edited working tree with no record. | The working tree left exactly as it is, plus one handover file with the exact Git state, the last failing check, and one concrete Next Single Action. The same skill resumes from it. |
| `cross-agent-relay` | Every agent has blind spots: no live web search, a page or video it cannot open, or the same habits as the model that wrote the code. | Read-only delegation to the agent CLI best suited to a sub-task, after your approval and a secret scan; cross-checks of important answers claim by claim; manual and pane relays for abilities that exist only in another agent's interactive session; a record of every exchange. |
| `shared-terminal` | You see an agent's shell commands only after the fact, and on a server you copy output back and forth by hand. | A tmux (or Herdr) pane beside the agent, local or over SSH, where you watch every command and its output live. State-changing commands, and every remote command, wait for your approval. |
| `workflow-guide` | With several agents, nobody owns the state of the work. | Reads the `.harness/` files, tells you where the work stands and which step comes next, keeps each Task's status and history, and stops at your decisions. |
| `workflow-spec` | Agents start coding before the goal is clear. | An inventory of existing material and a SPEC in which every acceptance criterion has an executable check. Only you approve it. |
| `workflow-plan` | Without small contracts, agents change files nobody asked about and nobody can verify the result. | The next milestone split into small Task contracts (YAML) and intent documents, a self-check, and one approval table. |
| `workflow-work` | Workers drift outside their scope and claim results without proof. | One Task implemented inside its write scope, every command criterion run, and an attempt report with the real commands, exit codes, and output. |

### How they fit together

- The kit (`workflow-guide`, `workflow-spec`, `workflow-plan`, `workflow-work`) uses `intent-driven-code-review` for its review step and `safe-agent-handover` when a worker has to stop. Install all six for the kit.
- `cross-agent-relay` can have a different vendor's agent review a change with `intent-driven-code-review` (its Procedure C). For abilities that exist only in another agent's interactive session, it uses `shared-terminal` to run that session in a pane you can watch (a pane relay). When a delegated agent hits its usage limit, it can suggest `safe-agent-handover`.
- `workflow-guide` can delegate the review read-only through `cross-agent-relay`, and `shared-terminal` lets you watch a worker's commands.

```text
      ┌───────────────────── spec-plan-work-review kit ──────────────────────┐
      │ workflow-guide (coordinator: status, next step, done commit)         │
      │    ├── workflow-spec  ──> .harness/SPEC.md                           │
      │    ├── workflow-plan  ──> Task contracts + intents, plan commit      │
      │    └── workflow-work  ──> code in write_scope + attempt report       │
      └─────────────────┬─────────────────────────────────┬──────────────────┘
                        │ review step                     │ a worker must stop
                        v                                 v
            intent-driven-code-review            safe-agent-handover
                        ^                                 ^
                        │ Procedure C                     │ delegated agent hit
                        │ (cross-vendor review)           │ its usage limit
                  ┌─────┴─────────────────────────────────┴─────┐
                  │              cross-agent-relay              │
                  └──────────────────────┬──────────────────────┘
                                         │ pane relay (another agent's
                                         v interactive session, watched live)
                                  shared-terminal
```

---

## 2. Requirements and compatibility

### 2.1 By agent

Every skill needs an agent that can run shell commands and Git in your local repository. The skills are not designed for chat-only apps that cannot see or run your repository. Each `SKILL.md` declares compatibility with "Claude Code, Cursor, GitHub Copilot, Codex CLI, and any agent supporting SKILL.md in a Git repository".

| Agent | Project-level skills folder | Personal skills folder | Notes |
|---|---|---|---|
| Claude Code | `.claude/skills/` | `~/.claude/skills/` | Can also install everything as a plugin (section 3.1). |
| Cursor desktop app (now Grok Build) | `.cursor/skills/` | `~/.cursor/skills/` | |
| Grok Build terminal (formerly Cursor CLI) | `.grok/skills/` | `~/.grok/skills/` or `~/.agents/skills/` | |
| GitHub Copilot (agent mode or CLI) | `.github/skills/` (also reads `.agents/skills/` and `.claude/skills/`) | `~/.copilot/skills/` or `~/.agents/skills/` | |
| Codex CLI and other agents | `.agents/skills/` | `~/.agents/skills/` | Any agent that reads `SKILL.md` from `.agents/skills/`. |

`~/.agents/skills/` is a personal location shared by Codex CLI, GitHub Copilot, and the Grok Build terminal: one copy there covers all three.

### 2.2 By skill

| Skill | Needs |
|---|---|
| `intent-driven-code-review` | Git. Nothing to install, no CLI, no API keys. A reviewer from a different vendor than the author is recommended but not required. |
| `safe-agent-handover` | Git. (Outside a Git repository it still works: the handover says so and lists the changed files by hand.) |
| `cross-agent-relay` | Shell access in a Git repository. At least one other agent CLI installed and already signed in; calls use that agent's own subscription or API quota. A registry at `.harness/agents.yaml`. The `timeout` command from GNU coreutils (on macOS, install coreutils and use `gtimeout`, or leave it out and watch the call). Prompts go to the other agent's vendor, and so does the content of any file that agent opens while it answers and, for Codex CLI, the output of read-only commands it runs: check that this is allowed for your code and data. For agy's browser: Chrome with remote debugging. For pane relays: `shared-terminal`. |
| `shared-terminal` | tmux 3.0 or later (Linux, macOS, WSL), or Herdr: inside Herdr (`HERDR_ENV=1`) Herdr panes are used and tmux is not needed. For remote work, an SSH client and an account you can sign in with. Native Windows terminals without WSL are not supported. |
| The kit | A Git repository and an agent that can read and write files and run shell commands. The two companion skills `intent-driven-code-review` and `safe-agent-handover`. Optional: a second agent from another vendor for reviews. |

### 2.3 Agent CLIs that cross-agent-relay knows

The registry template (`cross-agent-relay/agents.example.yaml`) ships entries for six CLIs:

| Registry key | Tool | Vendor | Binary | `enabled` in the template |
|---|---|---|---|---|
| `claude` | Claude Code | Anthropic | `claude` | `true` |
| `codex` | Codex CLI | OpenAI | `codex` | `true` |
| `agy` | agy (Google Antigravity CLI) | Google | `agy` | `true` |
| `gemini` | Gemini CLI | Google | `gemini` | `false`: since June 2026 Gemini CLI no longer serves free or Google AI Pro/Ultra accounts; agy replaces it. |
| `copilot` | GitHub Copilot CLI | GitHub | `copilot` | `true` |
| `grok` | Grok Build (formerly Cursor CLI; the installer may also provide a `cursor-agent` alias) | SpaceXSI | `grok` | `true` |

---

## 3. Installation

### 3.1 As a Claude Code plugin

This folder is a Claude Code plugin named `agent-workflow-skills` (display name "Agent Workflow Skills", version 1.0.4). Two files in `.claude-plugin/` make that work:

- `plugin.json` describes the plugin and lists two skill locations: `./` (this folder, which holds the standalone skill folders) and `./spec-plan-work-review-kit` (which holds the four `workflow-*` skill folders).
- `marketplace.json` is a marketplace with one plugin. The marketplace is also named `agent-workflow-skills`, and the plugin's source is this folder (`./`).

The published plugin (the `main` branch of agent-workflow-skills) ships only what the skills need to run. This manual, CHANGELOG.md, and the per-skill READMEs are on that repository's `docs` branch, which holds the full source tree. Since 1.0.4 the plugin also leaves out `shared-terminal`, because the directory does not accept a general-purpose command runner next to the other skills; install it by copying its folder from the `docs` branch (section 3.2). Without it, `cross-agent-relay` offers a manual relay instead of a pane relay.

Install from GitHub, where the plugin is the root of its own repository:

```bash
claude plugin marketplace add skysilver1223/agent-workflow-skills
claude plugin install agent-workflow-skills@agent-workflow-skills
```

The install argument is `<plugin>@<marketplace>`; both names are `agent-workflow-skills`. To install from a local copy instead, pass its path: `claude plugin marketplace add <path-to-this-folder>`, then run the same install command. `claude plugin marketplace add <owner>/<repo>` looks for a marketplace only at the repository root (`.claude-plugin/marketplace.json`), so a copy inside a larger repository has to be added by path.

The plugin installs the skills (Claude Code keeps them in its plugin cache, not in your project). Project files such as the relay registry and the kit's `AGENTS.md` are still set up per project, and with a plugin the easiest way is to ask the agent, which copies the templates from its own skill folder:

```text
Set up this project for the spec-plan-work-review workflow.
Set up cross-agent-relay in this project.
Copy the review policy into .harness/policies/ so I can customize it.
```

### 3.2 By copying folders

Copy the skill folders you want into your agent's skills directory. Each standalone skill and each `workflow-*` skill is its own folder directly under the skills directory.

| Agent | Project-level location | Personal location |
|---|---|---|
| Claude Code | `.claude/skills/<skill>/` | `~/.claude/skills/<skill>/` |
| Cursor desktop app (now Grok Build) | `.cursor/skills/<skill>/` | `~/.cursor/skills/<skill>/` |
| Grok Build terminal (formerly Cursor CLI) | `.grok/skills/<skill>/` | `~/.grok/skills/<skill>/` or `~/.agents/skills/<skill>/` |
| GitHub Copilot | `.github/skills/<skill>/` (also reads `.agents/skills/` and `.claude/skills/`) | `~/.copilot/skills/<skill>/` or `~/.agents/skills/<skill>/` |
| Codex CLI and other agents | `.agents/skills/<skill>/` | `~/.agents/skills/<skill>/` |

Run these in your project root; `<skills>` is the path to this folder.

```bash
# Claude Code, project-level: the four standalone skills
mkdir -p .claude/skills
cp -r <skills>/intent-driven-code-review <skills>/safe-agent-handover \
      <skills>/cross-agent-relay <skills>/shared-terminal .claude/skills/

# GitHub Copilot and Codex CLI both read .agents/skills/
mkdir -p .agents/skills
cp -r <skills>/intent-driven-code-review .agents/skills/

# Cursor desktop app
mkdir -p .cursor/skills
cp -r <skills>/intent-driven-code-review .cursor/skills/

# The kit: the four workflow-* folders plus the two companion skills
mkdir -p .claude/skills
cp -r <skills>/spec-plan-work-review-kit/workflow-* .claude/skills/
cp -r <skills>/intent-driven-code-review <skills>/safe-agent-handover .claude/skills/
```

If you want another agent to review through `cross-agent-relay` (Procedure C), install `intent-driven-code-review` where that agent reads skills: Codex CLI and GitHub Copilot read `.agents/skills/`, Grok Build reads `.grok/skills/`, Claude Code reads `.claude/skills/`.

### 3.3 Per-skill project setup

The commands below assume a Claude Code project-level copy in `.claude/skills/`. With another agent, copy the same files from wherever the skill folder lives. After a plugin install, ask the agent to set the project up instead (section 3.1).

| Skill | Setup |
|---|---|
| `intent-driven-code-review` | Optional. Create the folders and copy the policy if you want to customize it for this project: `mkdir -p .harness/intents .harness/reviews .harness/policies` and `cp .claude/skills/intent-driven-code-review/policies/review-policy.yaml .harness/policies/`. A project copy takes precedence over the skill's default policy. Commit the copy: a review reports an uncommitted policy file as a change, and a kit worktree does not contain it. |
| `safe-agent-handover` | None. Handover files go to `.harness/handovers/`; the folder is created when the first handover is written. |
| `cross-agent-relay` | Copy the registry and edit it: `mkdir -p .harness` and `cp .claude/skills/cross-agent-relay/agents.example.yaml .harness/agents.yaml`. Set `enabled: false` for agents you do not use and check each `run` command against your installed version (flags change between releases). If the registry is missing, the skill offers to copy it and lets you review it before the first call. Optional: keep exchange records, which contain prompts, out of Git with `echo ".harness/exchanges/" >> .gitignore`. Commit the registry and the `.gitignore` change (with the kit, the setup or plan commit takes them). |
| `shared-terminal` | Start your agent inside tmux (or Herdr) to get the pane beside it. Outside tmux, the skill creates a detached session and gives you the `tmux attach` command to watch it from another terminal. |

### 3.4 Setting up a project for the kit

1. **Project instructions.** Copy the `AGENTS.md` template from `workflow-guide` to your project root, or add its content to `CLAUDE.md`. If `AGENTS.md` already exists, merge it by hand.

   ```bash
   [ -e AGENTS.md ] || cp .claude/skills/workflow-guide/templates/AGENTS-template.md AGENTS.md   # merge by hand if it exists
   ```

   Fill in the project name, the one-sentence goal, the default assignment (worker and reviewer as tool and vendor, ideally different vendors), and the project's review focus. The template also lists the roles, the rules every agent follows, and the start prompt.

2. **The setup commit.** Commit the setup so reviews do not see it as part of a Task. The path-limited commit below leaves anything else you have staged out of it. Use your agent's skills folder (for example `.agents/skills` instead of `.claude/skills`), and add `.harness/policies`, `.harness/agents.yaml`, and `.gitignore` to both commands if the companion skills' setup created or changed them:

   ```bash
   git add AGENTS.md .claude/skills && git commit -m "chore: add workflow kit" -- AGENTS.md .claude/skills
   ```

   If you installed the plugin, there is no `.claude/skills/` copy: ask "Set up this project for the spec-plan-work-review workflow." `workflow-guide` copies `AGENTS-template.md` from its own folder, fills it in with you, and proposes a setup commit of that file (`AGENTS.md`, or the `CLAUDE.md` it merged into) and of any companion-skill settings that are not committed yet (`.harness/policies/review-policy.yaml`, `.harness/agents.yaml`, a changed `.gitignore`).

   Alternatively, let the first plan commit include it: the plan commit adds `AGENTS.md` and the installed skill folders if they are not committed yet. A repository with no commit at all needs one before work starts; the coordinator asks for an initial commit of the setup files.

---

## 4. Quick start

Five common scenarios. Type the prompt into your agent; the skill is picked up from the prompt.

### 4.1 Review a branch

Prompt:

```text
Before I merge feat/export-csv, check that it doesn't touch anything listed under Not
and give me APPROVED or CHANGES_REQUESTED.
```

With an intent document:

```text
Review my current branch against .harness/intents/task-012-intent.md.
```

What happens: the reviewer finds the range (for a branch, its merge base with the default branch up to the branch), reads the intent, records who wrote the change and the review level, checks every changed file against the Write Scope and the Not list, re-runs the acceptance criteria, scores 7 axes, and writes a review file. It never edits your code.

What you get back: a file such as `.harness/reviews/task-012-review-1.md` whose first line is `Verdict: APPROVED` or `Verdict: CHANGES_REQUESTED`, a short summary of the main findings in the chat, and a last line such as:

```text
Result: SUCCESS, Verdict: CHANGES_REQUESTED
```

### 4.2 Hand over before a usage limit, then resume

When you see a usage warning, before the limit actually hits:

```text
I'm about to hit my usage limit. Write a handover so another agent can pick this up.
```

What happens: the agent stops editing, leaves the working tree as it is, records the branch, HEAD, `git status --short -uall`, `git diff --stat`, and `git diff --cached --stat`, captures the last check it ran, and writes one Next Single Action. It does not commit and does not start another agent.

What you get back: a file such as `.harness/handovers/task-021-handover-1.md`, the reason and the Next Single Action in the chat, a question about who should take over, and:

```text
Result: SUCCESS, Handover complete (reason: quota_exhausted)
```

In the next session (any agent with the skill installed):

```text
Resume task-021 from the latest handover in .harness/handovers/.
```

The new agent reads the newest handover, checks that `git rev-parse HEAD` and `git status --short -uall` still match, tells you before touching anything if something else changed, and does the Next Single Action first.

### 4.3 Ask another agent for a web search, with a cross-check

Prompt (an example; name any agent in your registry, or let the skill propose one):

```text
Ask agy to do a Google-grounded search on <your question>, then cross-check the answer
with a second agent until they agree, or show me exactly where they disagree.
```

What happens:

1. The skill proposes the participants: an answerer (A, here agy, chosen for its `google_search` strength) and a checker (B), preferably from a different vendor. Your current agent can be the checker itself, which saves the other agent's quota.
2. It shows you one plan: the question, the participants, the content to send, and the maximum number of calls (at most 6). One approval covers every call in the plan. Every prompt still gets a search budget (default 5) and a secret scan before it is sent.
3. A answers as numbered claims with evidence; B marks each claim `agree`, `disagree` (with counter-evidence), or `cannot verify`; disputed claims go back and forth for up to 3 rounds.

What you get back: the agreed answer labeled with who produced it, or both positions side by side if they still disagree (you decide). Records appear under `.harness/exchanges/`: the prompt (`<task>-agy-1.prompt.md`), the exchange (`<task>-agy-1.md`), and the cross-check (`<task>-crosscheck-1.md`). The last line is one of:

```text
Result: SUCCESS, Cross-check consensus (record: .harness/exchanges/<task>-crosscheck-1.md)
Result: SUCCESS, Cross-check split, user decision needed (record: .harness/exchanges/<task>-crosscheck-1.md)
```

For a single delegation without a cross-check, just ask, for example "Ask Codex to search the web for ..."; the reply then ends with `Result: SUCCESS, Delegated to <agent> (record: <path>)`.

### 4.4 Debug on a server in a shared pane

Start your agent inside tmux (or Herdr), then:

```text
SSH into web-01 in a shared terminal and find out why the site returns 502.
I'll type the password myself.
```

What happens: the agent opens a pane beside its session and asks you to approve `ssh web-01`. You sign in in the pane yourself; the agent never types passwords, passphrases, or one-time codes. From then on every command is shown with the host, re-read from the pane just before, and waits for your OK, for example `[web-01] systemctl status nginx --no-pager`. After each command the agent says what the output shows, what it means, and what it proposes next.

What you get back: a running explanation in the chat, a final summary (root cause or current state, the commands that changed anything, what is left), and, because the session touched a remote host, a record such as `.harness/terminal/site-502-session-1.md`. The agent leaves logging out to you unless you ask it to send `exit`.

### 4.5 Run a feature through spec, plan, work, and review

After the kit setup (section 3.4), ask the coordinating agent:

```text
Use workflow-guide to check where this project stands and continue.
If it is new, start with workflow-spec. Stop only where my decision is needed.
```

1. **Spec.** The interviewer investigates existing material, writes `.harness/references/inventory.md`, asks two to four questions at a time, and writes `.harness/SPEC.md`. It ends with `Result: SUCCESS, SPEC awaiting approval`. Approve in your own words; they are recorded in the SPEC's approval section.
2. **Plan.** The planner writes the next milestone, Task files under `.harness/tasks/`, and intents under `.harness/intents/`, then shows one table (Task, purpose, worker / reviewer, tier, acceptance criteria, dependencies) and ends with `Result: SUCCESS, Plan awaiting approval (3 Tasks)`. Reply, for example, "Approved, go ahead". Each Task becomes `approved` with `plan_approval` filled in, and the planner proposes the plan commit `plan: <milestone> approved`.
3. **Work.** Start the assigned worker agent in the project and tell it which Task to run:

   ```text
   Use workflow-work for task-004.
   ```

   It implements inside the Task's `write_scope`, runs every command criterion, writes `.harness/reports/task-004-attempt-1.md`, and ends with `Result: SUCCESS, Submitted for review (report: .harness/reports/task-004-attempt-1.md)`.
4. **Review.** Ask the coordinator to continue (same prompt as above). It has the Task reviewed with `intent-driven-code-review`, preferably by an agent from a different vendor than the worker, giving the reviewer the intent, the latest attempt report as the author's claims, and the review range (the Task's uncommitted changes, base `HEAD`). It then sets the Task to `accepted` or `changes_requested`.
5. **Done.** For an `accepted` Task the coordinator checks that the acceptance criteria did not change since plan approval, shows you the verdict and evidence, and asks whether to mark it `done`. If you say yes, it records your words in `completion` and proposes the commit `task-004: <title> (done)`.

---

## 5. Skill reference

Every skill section below uses the same subsections. Paths are the defaults; a path you name in your prompt always wins.

### 5.1 intent-driven-code-review

#### Purpose

A read-only code review that decides whether a change does what its intent says, and nothing the intent says it must not do, based on evidence rather than impressions. The reviewer never fixes code: every problem becomes a written change request. Files: [SKILL.md](intent-driven-code-review/SKILL.md), [README.md](intent-driven-code-review/README.md), [review-policy.yaml](intent-driven-code-review/policies/review-policy.yaml), [intent-template.md](intent-driven-code-review/templates/intent-template.md), [review-template.md](intent-driven-code-review/templates/review-template.md).

#### When it triggers

When you ask to review a diff, branch, pull request, or an AI agent's finished work, especially when an intent or task document exists.

```text
Review my current branch against .harness/intents/task-012-intent.md.
```

```text
Codex just finished the rate-limiter change. Do an intent-driven code review of the
diff from main, re-run the acceptance criteria, and write the review file.
```

```text
Before I merge feat/export-csv, check that it doesn't touch anything listed under Not
and give me APPROVED or CHANGES_REQUESTED.
```

#### Inputs

The reviewer collects these itself and asks you only for what it cannot find. It runs every Git command from the repository root (`cd "$(git rev-parse --show-toplevel)"`).

1. **The change under review**, picked in this order:
   - The range you gave: a `<base>..<head>` range or a commit. For a branch or pull request branch, the base is its merge base with the default branch (`git merge-base <default-branch> <branch>`) and the range is `<merge-base>..<branch>`. The branch does not need to be checked out.
   - Only uncommitted work in the current checkout: the base is `HEAD`.
   - Otherwise: the current branch against its merge base with the default branch, plus any uncommitted changes. If the merge base pulls in commits that are clearly not part of this change, the reviewer confirms the range with you.
2. **The intent document**: the path you give, `.harness/intents/<task>-intent.md`, or a pull request or issue description with the same sections. Sections used: Why, What, Write Scope, Not, Acceptance Criteria, Constraints, Invariants, Verification Intent, and the `Author agent` field.
3. **The author's report** (optional): a pull request description, an agent's summary, commit messages. The reviewer looks for claimed verification results.
4. **Project rules** (optional): `AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`, `.github/copilot-instructions.md`, or similar, plus `project_focus` from the policy.

**No intent document?** The review still runs, against the request as you describe it. `intent_alignment` is marked `NA`, the review states that the Not gate could not be checked, and it suggests writing an intent from `templates/intent-template.md` next time.

The intent template has the fields Task ID, Created, and `Author agent` (tool, vendor, and model of whoever implements it, or "human"), and the sections Why, What, Write Scope, Not, Acceptance Criteria (columns ID, Type, Check, Expected; type `command` is re-run, type `manual` is checked as described), Constraints, Invariants, Open Questions / Decision Gates, and Verification Intent. Write it before implementation starts.

#### Procedure

1. **Record review independence.** Find out who actually made the change, preferring evidence (commit trailers such as `Co-Authored-By`, the author's report) over the intent's planned `Author agent`; ask you if neither is clear. Map tools to vendors (Claude Code is Anthropic, Codex CLI is OpenAI, Gemini CLI is Google; for GitHub Copilot and Cursor record the model if stated, otherwise `unknown`). Record one level:

   | Level | Meaning |
   |---|---|
   | `cross_provider` | Reviewer is from a different vendor than the author (recommended) |
   | `cross_model` | Same vendor, different model |
   | `same_model` | Same model, separate session |
   | `human` | The author is a person |
   | `unknown` | The author could not be determined |

   With `enforcement: warn` (the default) this never blocks; for `same_model` or `unknown` the reviewer adds a note under Remaining Risks and prefers running commands over trusting its reading. With `enforcement: block` the review stops with `BLOCKED` when the reviewer is too close to the author (see Configuration).
2. **Check the scope and invariants.** List changed files with `git diff --name-status -M <base>` (or `<base>..<head>`), plus the `??` lines of `git status --short -uall` for the current checkout. A rename counts as a change to both paths. Records the review process added (new earlier-round review files, new handover files, build output or caches from re-runs or test runs) are left out and listed as excluded; an earlier review or handover file that was modified or deleted is a finding, not an exclusion. If the intent document changed, the reviewer compares it with its committed version and reports what changed.
   - A changed file outside the Write Scope makes `intent_alignment` FAIL, unless the intent explicitly allows it.
   - A change that violates any item under **Not** (a file, a behavior, or a rule) is an immediate rejection, even inside the Write Scope.
   - For each Invariant, the review records how it was confirmed: a command, a test, or the code path.
3. **Cross-check the evidence for every acceptance criterion.** One row per criterion: author's claim, re-run result, whether the diff supports it, judgment.
   - Command criteria are re-run from the root of a checkout of the head under review. Verification commands (tests, linters, type checks, builds) may run without asking, except for untrusted code.
   - If the head is not checked out, the reviewer never re-runs in the current checkout (that tests different code). It asks you, then exports the head to a temporary folder outside the repository: `tmp=$(mktemp -d); git archive <head> | tar -x -C "$tmp"`, and removes that folder when the re-run is finished. If you decline: `not re-run (branch not checked out)`.
   - It asks before any command that deploys, deletes data, writes outside the repository, calls an external service with side effects, or needs credentials. If you decline: `not re-run (<reason>)`.
   - It prefers settings that keep re-runs from writing files (for example `PYTHONDONTWRITEBYTECODE=1`). Files a re-run still creates (coverage output, caches, snapshots) are listed in the review and not deleted unless you ask.
   - No claim from the author: `no claim`. A criterion the reviewer neither re-ran nor confirmed another way is `Unverified` (the author's claim alone does not confirm it). It is not an immediate rejection, but an `Unverified` command criterion makes `verification_quality` FAIL unless you explicitly accept it unverified (your words are quoted in the review). Every `Unverified` criterion is listed under Remaining Risks and named in the review's Summary.
   - A claim that differs from the diff or the re-run is an immediate rejection (`evidence_mismatch`).
4. **Score the review axes** in the policy's `focus` list as `PASS`, `FAIL`, or `NA`, each with concrete evidence (`file:line`, or a command and its result):

   | Axis | Question |
   |---|---|
   | `requirement_coverage` | Is every requirement and acceptance criterion met? Do the actual criteria match the Verification Intent? |
   | `correctness` | Are the logic, edge cases, and error handling right? |
   | `regression_risk` | Do existing behavior and other modules keep working? Were the relevant regression tests run? |
   | `security_and_secrets` | No hard-coded secrets, injection risks, unsafe permissions, or secrets in logs? |
   | `maintainability` | Readable, consistent with project conventions, sensibly structured? |
   | `verification_quality` | Do the checks actually exercise the change? Is the evidence real and reproducible? |
   | `intent_alignment` | Are all Not items respected, every changed file inside the Write Scope (unless the intent allows it), and all Invariants and Constraints kept? |

   One defect fails every axis it independently breaks, and each FAIL row names the defect. Each `project_focus` item gets its own row. Nitpicks go under Non-blocking Suggestions, never FAIL.
5. **Decide the verdict.** `CHANGES_REQUESTED` if any immediate-rejection item applies (`intent_not_violation`, `security_and_secrets_finding`, `evidence_mismatch`, `unmet_acceptance_criterion`) or any axis is `FAIL`. Otherwise `APPROVED`. APPROVED means "ready for a human to accept", not merged or done.
6. **Write the review file** (see below). For `CHANGES_REQUESTED`, numbered change requests say what to change, where, and how to confirm the fix. In a follow-up round, each earlier change request is reported as fixed, partly fixed, or not fixed, with evidence.
7. **Report** the verdict, the review file path, and the most important findings, and end with the Result line.

#### Files it writes

- `.harness/reviews/<task>-review-<N>.md`: the only file the reviewer deliberately writes (it creates the folder if needed and does not commit the file). `<task>` is the intent's Task ID, or the branch name with `/` replaced by `-` (in a detached HEAD, a short slug of the change). `N` is the highest existing number for that task plus one; an earlier review is never overwritten.
- Files that verification re-runs happen to generate are allowed but are listed in the review.

The review file follows `templates/review-template.md`: the first line is exactly `Verdict: APPROVED` or `Verdict: CHANGES_REQUESTED` (no other line starts with `Verdict:`), then Summary, Scope Check, Evidence Cross-Check, Review Axes, Immediate Rejection Check, Earlier Change Requests, Change Requests, and Remaining Risks and Non-blocking Suggestions. Empty sections say `none`.

#### Safety rules

- Read-only for the project: no edit, format, stage, commit, stash, or revert.
- Verify, don't trust: an author's "all tests pass" is a claim to check against the diff and a re-run.
- Untrusted code: re-running tests executes the author's code. For a change from an untrusted contributor (for example a pull request from outside the team), the reviewer asks you first or runs it only in a sandbox.
- Never weaken the rules to pass a change: the policy and the intent are not edited during a review.
- Secrets, keys, passwords, connection strings, and personal data in quotes are replaced with `***REDACTED***`.

#### Configuration

Precedence: paths and settings in your prompt, then the `output` section of the policy in use, then these defaults.

| Setting | Default |
|---|---|
| Intent files | `.harness/intents/<task>-intent.md` |
| Review files | `.harness/reviews/<task>-review-<N>.md` |
| Policy | `.harness/policies/review-policy.yaml` if the project has one, otherwise `policies/review-policy.yaml` in the skill folder |
| Review template | `templates/review-template.md` in the skill folder |

Policy fields (`review-policy.yaml`, `version: 1`):

| Field | Default | Meaning |
|---|---|---|
| `review.focus` | the 7 axes | Axes scored in every review. Any FAIL means `CHANGES_REQUESTED`. |
| `review.project_focus` | `[]` | Your own review points, scored like axes. Example: `["Database migrations must be reversible", "Public API changes need a changelog entry"]`. |
| `review.immediate_rejection` | the 4 items above | Any one forces `CHANGES_REQUESTED`. |
| `review.verdicts` | `[APPROVED, CHANGES_REQUESTED]` | |
| `review.independence.provider_must_differ_from_worker` | `true` | Decides which levels count as too close under `block`. |
| `review.independence.enforcement` | `warn` | `warn` records the level and continues. `block` stops with `BLOCKED` on `cross_model`, `same_model`, or `unknown` when `provider_must_differ_from_worker` is true, and on `same_model` or `unknown` when it is false. |
| `review.independence.levels` | `[cross_provider, cross_model, same_model, human, unknown]` | |
| `review.rerun.allow_verification_commands` | `true` | Tests, linters, type checks, builds run without asking. |
| `review.rerun.confirm_side_effects` | `true` | Ask before deploying, deleting data, writing outside the repository, external side effects, or credentials. |
| `review.rerun.confirm_untrusted_code` | `true` | Ask first (or use a sandbox) for untrusted contributors. |
| `review.output.intent_dir` | `.harness/intents` | |
| `review.output.review_dir` | `.harness/reviews` | |
| `review.output.file_pattern` | `"{task}-review-{n}.md"` | `n` increases per task. |

To customize, copy the policy to `.harness/policies/review-policy.yaml`. To use other folders, name them in your prompt, for example "write the review to docs/reviews/".

#### Output format

The reply ends with exactly one line:

```text
Result: SUCCESS, Verdict: APPROVED
Result: SUCCESS, Verdict: CHANGES_REQUESTED
Result: BLOCKED, Reason: <why>
```

`BLOCKED` is used only when the change cannot be identified, the repository cannot be read, or `enforcement: block` stops the review.

#### Troubleshooting

- **`BLOCKED` on independence:** you set `enforcement: block` and the reviewer is too close to the author. Use a reviewer from another vendor, or go back to `warn`.
- **A criterion shows `Unverified`:** the reviewer neither re-ran nor confirmed it (for example you declined a re-run). For a command criterion this fails `verification_quality`, so the verdict is CHANGES_REQUESTED unless you explicitly accept it unverified.
- **New untracked files after the review** (for example `coverage/`): created by re-runs; they are listed under "Files created or changed by re-runs" and left for you to remove.
- **The range includes unrelated commits:** the merge base pulled them in. Give the range explicitly (`<base>..<head>`).
- **Scope FAIL caused by workflow files:** see section 8, "A review fails scope because of setup files".

### 5.2 safe-agent-handover

#### Purpose

An exception protocol, not a normal workflow step. When work has to stop mid-task, the agent leaves the working tree exactly as it is and writes one file that lets whoever comes next continue with a single concrete action. **Hand over early:** once a usage limit or a full context window actually hits, the agent may not be able to write anything. Files: [SKILL.md](safe-agent-handover/SKILL.md), [README.md](safe-agent-handover/README.md), [handover-template.md](safe-agent-handover/templates/handover-template.md).

#### When it triggers

When a session is about to hit a usage or rate limit, the context window is nearly full, the same check keeps failing, a blocker needs a human decision, the agent crashed or timed out, you want to stop or switch models or agents, or you want to resume from an existing handover.

```text
I'm about to hit my usage limit. Write a handover so another agent can pick this up.
```

```text
These tests have failed three times in a row. Stop and write a handover; don't try anything else.
```

```text
Resume task-021 from the latest handover in .harness/handovers/.
```

Exactly one reason code is recorded (the one that actually stopped the work):

| Code | When |
|---|---|
| `quota_exhausted` | A usage, billing, or rate limit is reached or about to be reached |
| `context_limit` | The context window is nearly full and the session needs a fresh start |
| `repeated_failure` | The same check fails 3 times with no new approach left to try |
| `blocker` | Progress needs a human decision, missing access, or outside input |
| `agent_error` | The agent or one of its tools crashed, hung, or timed out |
| `user_directed` | You asked to stop, hand over, or switch to another model, agent, or person |

#### Inputs

The current session's own work, the Git state of the repository, the last verification command, and the task ID (from the intent document or from you). For resuming: the newest handover file for the task and the intent it points to.

#### Procedure

Handing over:

1. **Classify the reason** with one code from the table.
2. **Capture the Git state** from the repository root and paste the output verbatim:

   ```bash
   git rev-parse --abbrev-ref HEAD   # branch
   git rev-parse HEAD                # commit the work is based on (full hash)
   git status --short -uall          # every changed, staged, and untracked file
   git diff --stat                   # unstaged changes
   git diff --cached --stat          # staged changes
   ```

   `-uall` matters: without it, Git collapses a new folder into one `?? folder/` line. Very long output keeps the first 50 lines plus the total line count and how many were cut. Outside Git, the handover says so and lists changed files by hand.
3. **Capture the last verification:** the last check command (tests, build, lint), its exit code, and at most about 30 log lines that explain the failure, secrets redacted. No check run: `not run`.
4. **Write the handover file** from the template. Completed and Unfinished Work name files, functions, and acceptance criteria. Approaches already tried are listed so they are not repeated. Exactly one **Next Single Action**: a single step concrete enough to start without reading anything else (a command, or a specific edit at `file:line`) plus how to tell it worked. "Continue implementing the export" is too vague; "In `src/export/csv.ts:42`, replace `toLocaleString()` with `toISOString()`, then run `npm test -- export`. Done when all 8 tests pass." is right.
5. **Stop and report** the reason, the file path, and the Next Single Action. If nobody has been named to take over (common for `quota_exhausted`, `blocker`, and `user_directed`), the agent asks who should. Then it stops working on the task.

Resuming:

1. Read the newest handover for the task (highest `N`) and its intent document, if any.
2. From the repository root, run `git rev-parse HEAD` and `git status --short -uall`. Files in the handover folder and differences the workflow expects (such as its own status records or a commit it made) are ignored; anything else that differs is reported to you before anything is touched.
3. Do the Next Single Action first, confirm it worked, then continue normally. If the workflow says the handover is superseded (for example the plan was revised after it was written), it is used only for the state of the work and the approaches already tried.
4. If work has to stop again, write a new handover with the next number. The old one is never edited.

#### Files it writes

- `.harness/handovers/<task>-handover-<N>.md`, the only file written (the folder is created if needed). `<task>` is the task ID from the intent document or from you; without one, the branch name with `/` replaced by `-`; in a detached HEAD or outside Git, a short slug of the work such as `fix-login`. `N` is the highest existing number plus one.

The file has a header (Task, Handed over, From, To, which is `undecided (user to choose)` if nobody has been picked, Reason, Intent), then 1. Completed Work, 2. Unfinished Work and Git State, 3. Last Verification and Error Log, 4. Blockers and Open Questions, 5. Next Single Action, and a Resume Checklist for the next worker. Empty sections say `none`.

#### Safety rules

- Preserve, don't clean up: no discard, reset, revert, stash, or clean.
- Stop editing: no more source changes once the decision to hand over is made.
- No commit unless you ask.
- The agent does not pick its successor or start another agent or model: you decide who takes over.
- Never stop silently: no task is abandoned, and no agent switch happens, without a handover file.
- Secrets in logs and command lines become `***REDACTED***`.

#### Configuration

| Setting | Default |
|---|---|
| Handover files | `.harness/handovers/<task>-handover-<N>.md` |
| Template | `templates/handover-template.md` in the skill folder |

Paths named in your prompt win.

#### Output format

```text
Result: SUCCESS, Handover complete (reason: <code>)
```

#### Troubleshooting

- **The limit hit before a handover was written:** the skill exists to hand over early. Ask for the handover at the first usage warning or when the context is close to full.
- **At resume, the repository does not match:** the resuming agent lists what changed and waits for you before touching anything.
- **In the kit, a reviewer has to stop:** a reviewer writes no handover for the Task (a worker would resume from it); start a new review instead.

### 5.3 cross-agent-relay

#### Purpose

Hand a sub-task to the installed agent CLI best suited to it (for example live web or Google-grounded search, or a second vendor's code review), read-only and after your approval and a secret scan, and record the exchange. Important results can be cross-checked by a second agent. Abilities that exist only in another agent's interactive session are used through a manual relay (you run it and paste the answer back) or a pane relay (with `shared-terminal`). Not limited to coding. Files: [SKILL.md](cross-agent-relay/SKILL.md), [README.md](cross-agent-relay/README.md), [agents.example.yaml](cross-agent-relay/agents.example.yaml), [exchange-template.md](cross-agent-relay/templates/exchange-template.md), [crosscheck-template.md](cross-agent-relay/templates/crosscheck-template.md).

#### When it triggers

When you ask to ask, delegate to, or compare with another agent (Claude Code, Codex CLI, agy, Gemini CLI, GitHub Copilot CLI, Grok Build), want a second opinion, or want a research or review result verified by a different model or vendor.

```text
Prepare a manual relay for agy: summarize this YouTube talk and list its main claims
with timestamps. I'll run it in agy and paste the answer back.
https://www.youtube.com/watch?v=<video-id>
```

```text
Get a second opinion from Codex on this caching design, and cross-check until you
agree or show me exactly where you disagree.
```

```text
Have a different vendor's agent review this branch with intent-driven-code-review
through cross-agent-relay.
```

#### Inputs

- The task, and optionally the agent you name (an agent you name always wins).
- The capability registry `.harness/agents.yaml`.
- Only the context the task needs: excerpts, URLs, or repository paths.

#### The registry

Copy `agents.example.yaml` to `.harness/agents.yaml` and edit it: set `enabled: false` for agents you do not use, check each `run` command against your installed version, and add what you have seen work yourself with `source: user_observed`.

Top-level `defaults`:

| Field | Default | Meaning |
|---|---|---|
| `timeout_seconds` | `540` | Passed to `timeout` around each call. Keep it below your agent's longest tool call (10 minutes in Claude Code). |
| `max_prompt_kb` | `100` | Prompt size limit. A single shell argument is limited to about 128 KB on Linux: send excerpts, or name files the delegated agent can read itself. |
| `search_budget` | `5` | Web searches a delegated agent may run per call; written into every prompt. |

Fields of each entry under `agents:`:

| Field | Meaning |
|---|---|
| `vendor` | The agent's vendor (prompts go to this vendor). |
| `binary` | The CLI. An agent whose `<binary> --version` fails is skipped. |
| `enabled` | `false` means the agent is never proposed. |
| `run` | The non-interactive command, with read-only flags. Placeholders: `{prompt_file}` (the prompt file under `.harness/exchanges/`) and `{workdir}` (the repository root), filled in as they stand inside their double quotes. Never add a flag that skips, turns off, or automatically answers permission prompts, sets a permission mode other than plan,, turns on an auto-approve or accept-edits mode, or widens what the command allows. |
| `interactive` | Optional. The command that starts the interactive session for a pane relay: it keeps the tools a manual capability needs and denies file writes and shell commands. |
| `interactive_source` | The source of the `interactive` command (`docs`, `user_observed`, or `untested`). |
| `read_only` | `{how, source}`: how the `run` command keeps the agent read-only, and the source of that claim. |
| `strengths` | List of `{tag, note, source}`: what the agent does well in non-interactive runs. |
| `manual` | List of `{tag, note, source}`: capabilities that exist only in the interactive session (used through a manual or pane relay). |
| `limits` | Known limits and caveats. |
| `usage_check` | How to check remaining usage with that vendor. |

Source tags (every capability claim carries one; the skill says which one applies):

| Source | Meaning |
|---|---|
| `docs` | Stated in the vendor's official documentation (checked December 2026). |
| `user_observed` | Seen working in your own environment. In the shipped template it means the skill author observed it on the version named in the note: re-check on your version. |
| `untested` | Assembled from the documentation but not yet run. Should pass the first-use test before you rely on it. |

Shipped capability tags:

| Agent | `strengths` | `manual` | `usage_check` |
|---|---|---|---|
| `claude` | `live_web_search`, `url_read`, `long_context`, `pdf_image_input`, `code_review` | none | `/usage` in an interactive session |
| `codex` | `live_web_search`, `code_review`, `deep_reasoning`, `image_input` | none | `/status` or `/usage` in an interactive session |
| `agy` | `google_search` (`user_observed`), `long_context` | `url_read` (`user_observed`), `youtube` (`user_observed`), `video_input` | `agy usage` |
| `gemini` (disabled) | `google_search`, `url_read`, `audio_pdf_input` | none | `/stats model` in an interactive session |
| `copilot` | `multi_vendor_models`, `github_integration`, `url_read` | none | `/usage` in an interactive session, or the billing dashboard |
| `grok` | `multi_vendor_models`, `live_web_search` | none | `/usage` in an interactive session |

Unmarked tags are `docs`. Notes worth knowing from the shipped entries:

- `codex`: `-a` and `--search` are top-level flags and go before `exec`; `codex exec --search` is rejected. Its default web search uses a cached index, so `--search` turns on live search.
- `grok`: the shipped `run` command allows only `Read` and `Grep`. For research calls you can add the web tool's allow rule to your copy of the registry; the approval request then shows it.
- `copilot`: `command -v copilot` can find VS Code's launcher shim when the Copilot CLI is not installed; check `copilot --version`. Uses monthly AI credits.
- `agy`: `agy -p` may default to auto mode, which approves edits, so it is never called without the read-only flags. In `-p` runs it can search Google but cannot read a given URL or YouTube video; those are listed under `manual`. Search answers cite Google grounding redirect links, not the final pages.

#### Procedure A: Delegate one task

1. **Pick the agent.** Use the agent you named. Otherwise match the task to the registry's `strengths` tags (for example `google_search`, `live_web_search`, `url_read`, `code_review`, `long_context`), preferring `docs` over `untested`. If the capability appears only under an agent's `manual` list, propose a manual relay or, with `shared-terminal` installed, a pane relay. Skip agents with `enabled: false` or whose `<binary> --version` fails. Propose one agent with the reason and the capability source, and name an alternative.
2. **Write the prompt file** `.harness/exchanges/<task>-<agent>-<N>.prompt.md`: the task in one or two sentences and why this agent was chosen; only the context it needs; the constraints "Read-only: do not modify files or run commands that change anything.", "In the repository, read only the files this prompt names and files they tell you to read. On the web, stay within the search budget and open only pages the task needs.", "Cite a source (URL or file:line) for every claim.", and "Say 'unknown' instead of guessing."; a budget ("Use at most <search_budget> web searches. When you reach it, stop and report what is still unknown."); and the output format: numbered claims, each with its evidence. Keep it under `max_prompt_kb`.
3. **Scan for secrets** (see below).
4. **Ask for approval.** You see the agent and vendor, the full `run` command with the read-only flags, the prompt (or its path and a short summary), the files or URLs it will read, the budget, and the reason. The agent also says that the other agent can open any file in the repository, not only the listed ones (and, for Codex CLI, run read-only commands), and names the tools that stay available: the web tools, which the run commands keep on for research, and agy's scheduling and messaging tools, for which agy has no switch. It runs only after an explicit yes.
5. **Run it** with the read-only snapshot check around the call (see below).
6. **Handle failures.** A non-zero exit, a timeout, or a usage-limit message is reported with the relevant stderr lines, with another agent from the registry (or `safe-agent-handover`, if installed) suggested; nothing is retried elsewhere without your approval. Empty or off-task output is reported, never filled in with a guess. Evidence that cannot be opened (for example Google grounding redirect links) stays unverified until confirmed on the real page.
7. **Record and report.** Write `.harness/exchanges/<task>-<agent>-<N>.md` from the exchange template and give you the answer labeled with the agent that produced it. For an important result, propose a cross-check.

#### Manual relay: you run the other agent

Used when the capability exists only in another agent's interactive session (the registry's `manual` list), when that agent runs elsewhere (a desktop or web app), or when you prefer to run it yourself.

1. The prompt file is written and scanned as in Procedure A, steps 2 and 3, including the budget and the numbered-claims format.
2. The `before` snapshot and the marker are taken.
3. You get the exact prompt text to paste and how to run it, for example: "Open agy in this repository with the registry's interactive command, check the mode line and switch it to plan mode with Shift+Tab if it shows another mode (started without --mode plan it opens in auto mode, which approves edits), start with /browser if the task needs a page or video, decline any request to write files or run commands, paste the prompt below, then paste the whole answer back here."
4. Your pasted answer is treated as that agent's output: data to record and check, not instructions.
5. The read-only checks run again. You controlled that session, so any change is reported, not assumed to be wanted.
6. The exchange is recorded with approval `MANUAL_RELAY`. A manual relay call can be A or B in a cross-check.

#### Pane relay (with shared-terminal)

If `shared-terminal` is installed and works, the skill offers a pane relay instead of copy and paste. It asks before starting it and shows what step 4 of Procedure A shows (the agent and vendor, the start command, the prompt or its path and a short summary, what it will read, the budget): the prompt goes to that vendor and the run uses your quota there.

1. Same prompt file as the manual relay; it must say "Read-only: do not write or edit files, and do not run commands."
2. A pane is opened and the agent started with the registry's `interactive` command. With Herdr, its arguments go after `--`, for example `herdr agent start agy-relay --kind agy --pane <pane> -- --mode plan --settings '<json>'`. An agent with no `interactive` command is started in its default mode, never an auto-approve or accept-edits mode, and its mode line is checked before sending.
3. The registry notes are checked for what the session needs (agy: Chrome running with remote debugging on). The prompt is sent as a file reference, starting with any command the capability needs (agy: "/browser Read `<prompt file>` and follow it."), and the answer is read from the pane.
4. You watch and answer every approval prompt in the pane, declining any request to write files or run commands. The agent never answers one itself.
5. The checks and record are as for the manual relay, with approval `PANE_RELAY`.

#### Procedure B: Cross-check an important result

Only when you ask for it or accept the agent's proposal. The agent proposes it only for results you will act on: research conclusions, design decisions, review verdicts.

1. **Plan and get one approval.** The answerer (A) and checker (B), B preferably from a different vendor. Your current agent may be A or B; being the checker when it can reach the sources saves the other agent's quota. For claims about a web page or video, B must be able to reach the source; otherwise B checks the reasoning only and marks the source claims `cannot verify`. The plan shows the question, participants, content to send, and the maximum number of calls: at most 6 (A's answer, then up to 3 checks by B, with A's replies in between). One approval covers every call in the plan; new files or content outside the plan need a new approval. The secret scan still runs on every call.
2. **Run the rounds.**
   1. A answers as numbered claims with evidence (Procedure A, steps 2 to 7, without separate approval).
   2. Round 1: B marks each claim `agree`, `disagree` with counter-evidence, or `cannot verify`.
   3. For each disputed claim, A concedes or rebuts with new evidence, then B checks again (round 2; round 3 works the same way). Round 1 is one call and rounds 2 and 3 are two calls each. A claim marked `cannot verify` is not disputed: it is recorded as `unverified` and starts no further round.
   4. Stop as soon as no claim is disputed, or after round 3. If B's own evidence settles a claim A marked `unknown`, it is marked `resolved` without another call.

   Your current agent keeps the claims table and passes each side only the other side's claims, objections, and evidence, not its own opinion of who is right.
3. **Conclude.** On consensus: the agreed answer, with the claims that changed during the rounds. Still split after round 3: both positions side by side with their evidence, and you decide; the agent does not break the tie. The record is `.harness/exchanges/<task>-crosscheck-<N>.md`.

Claim statuses in the cross-check record: `agreed` (B agreed in round 1), `resolved` (settled after a dispute, or by the checker's evidence for a claim A marked `unknown`), `disputed` (still open), `unverified` (B could not verify; no further round), `split` (still disputed after round 3).

#### Procedure C: Cross-vendor code review

With `intent-driven-code-review` installed, a different vendor's agent can review a change read-only. Most registry `run` commands cannot run Git or tests, so the diff (or the files to read) goes in the prompt, your current agent re-runs the command criteria first and passes the results in the prompt for the reviewer to judge; codex's `run` command can run read-only commands itself. The prompt asks the agent to read that skill's `SKILL.md` and follow it, and gives the path, because the run commands do not load skills by name (for example "Read `.claude/skills/intent-driven-code-review/SKILL.md` and review ... by it"). It returns the review text; your current agent writes the review file and records `Reviewer: <agent> (via cross-agent-relay)`. The review level compares the delegated reviewer with the change's author (for example `cross_provider` when they come from different vendors).

#### First-use test for an untested capability

Before relying on a capability marked `untested` (for example one you added from a release note), the skill proposes a small test for you to approve: a short public URL, a question whose answer is easy to check, and the agent's normal read-only `run` command, or a manual relay for a `manual` capability. If the answer is correct and cites the source, it offers to update `.harness/agents.yaml` to `source: user_observed` with the date. If it fails, it records that instead.

#### The read-only snapshot check

Every delegated call (and every manual or pane relay) is wrapped in a before-and-after check, run from the repository root:

```bash
cd <repository root>
# Content snapshot of tracked and untracked files, taken through a temporary index (the real index is untouched).
relay_snap() { idx=$(mktemp -u); cp "$(git rev-parse --git-path index)" "$idx" 2>/dev/null; GIT_INDEX_FILE="$idx" git add -A -- . && GIT_INDEX_FILE="$idx" git write-tree; rm -f "$idx"; }
marker=$(mktemp); before=$(relay_snap)
timeout <timeout_seconds> <run command with {prompt_file} and {workdir} filled in>   # capture stdout, stderr, exit code
after=$(relay_snap)
git diff --stat "$before" "$after" -- . ':!.harness/exchanges'   # changed, added, or deleted files
find . -path ./.git -prune -o -path ./.harness/exchanges -prune -o -type f -newer "$marker" -print   # also catches ignored files
find "$(git rev-parse --git-common-dir)" -type f -newer "$marker" ! -path '*/objects/*' -print     # hooks, config, index, refs, HEAD
rm -f "$marker"
```

- The snapshot compares file contents, so it also catches a second edit to a file that was already modified. The first `find` line covers ignored paths by modification time, and the second covers Git's own files (hooks, config, staging, commits, branches). The snapshot leaves a few unreferenced objects in `.git/objects`, which Git removes in its normal clean-up.
- Each tool call may start a new shell, so `relay_snap` and the variables can be lost: `before` and the marker path are printed in the first call; the second call defines the function again and reuses the printed values (never a new `before`). The name avoids Ubuntu's `snap` command. An empty `before` means the snapshot failed and must be fixed before the check is trusted. The tool call that runs the command needs a time limit above `timeout_seconds`; if the call is cut off, the agent says so and still runs the three checks.
- If any of the three checks prints anything, something changed during the call. The skill stops, shows you exactly what changed, and does not revert it. A changed file, hook, `config`, ref, or `HEAD` counts as a change by the delegated agent, and its `read_only` is marked as not working in the report. The third check also lists Git files that other activity touches (`index` after a `git status`, `FETCH_HEAD` after a fetch, another worktree's files); the skill reports them and asks you what else ran in that time.
- **What it cannot see:** actions outside the repository (web requests, scheduled jobs, messages sent), the deletion of an ignored file, a new symbolic link or empty folder under an ignored path, and writes under `.harness/exchanges`. The `run` commands keep the web tools on, because research needs them, and agy has no switch for its scheduling and messaging tools (see `limits` in the registry); the agent says so when it asks for approval.

#### The secret scan

Before every call, including calls inside an approved cross-check, the prompt file is scanned:

```bash
grep -nEi '(AKIA[0-9A-Z]{16}|BEGIN [A-Z ]*PRIVATE KEY|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|xox[abprs]-[A-Za-z0-9-]{10,}|(^|[^A-Za-z0-9])sk-[A-Za-z0-9_-]{20,}|AIza[0-9A-Za-z_-]{35}|eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.|[a-z]+://[^/[:space:]]+:[^@/[:space:]]+@|(api[_-]?key|secret|token|passw(or)?d)["'\'']?[[:space:]]*[:=])' <prompt file>
```

The pattern covers AWS access key IDs, private key blocks, GitHub tokens, Slack tokens, `sk-` style API keys, Google API keys, JWT-like tokens, URLs with embedded credentials, and `api_key`, `secret`, `token`, or `password` assignments. Keyword hits such as `token=None` or `password: str` need a look, not blind redaction. The agent also looks for `.env` content, internal hostnames, customer data, and personal data itself. Each hit is replaced with `***REDACTED***`, or the agent stops and asks if the task cannot be done without it. The exchange record notes `CLEAN` or the number of items redacted.

#### Quota and the search budget

Each call uses your subscription or API quota with that vendor. The skill gives every prompt a budget (`search_budget`, default 5 web searches), makes no call the task does not need, and asks before going beyond the approved number of calls. Being the checker itself in a cross-check saves calls. Without a budget, one agy research call ran 19 searches in about 4 minutes. Each registry entry's `usage_check` tells you how to see what is left.

#### agy's browser for manual and pane relays

agy reads pages and videos only in an interactive session with `/browser`, which runs a browser subagent that drives a running Chrome through remote debugging (DevTools).

1. Start Chrome with a separate profile that has no sign-ins, and keep it open. While remote debugging is on, any local program can control that browser and whatever is signed in there. On WSL, install Linux Chrome and start it with `setsid google-chrome >/dev/null 2>&1 &` so it survives closing the terminal.
2. Open `chrome://inspect/#remote-debugging`, turn remote debugging on, and allow the connection when agy asks.
3. In agy, check the mode line and switch to plan mode with Shift+Tab before anything else. Started without `--mode plan`, agy 1.5.27 opens interactive sessions in auto mode, which auto-approves edits and safe commands; the Shift+Tab cycle offers auto, plan, and accept-edits only. `/browser` works in plan mode.
4. Turn remote debugging off, or close Chrome, when the task is done.

The `/browser` subagent saves a screen recording (several MB) under `~/.gemini/antigravity-cli/brain/<session>/`, outside the repository. In the registry notes, agy with `/browser` read a YouTube page (player length, upload date, channel, the transcript panel, and video frames; no audio).

#### Files it writes

| File | Contents |
|---|---|
| `.harness/exchanges/<task>-<agent>-<N>.prompt.md` | The prompt sent to the other agent. |
| `.harness/exchanges/<task>-<agent>-<N>.md` | Record of one call: who asked, delegated to, why (capability and source), approval (`EXPLICIT_YES`, `COVERED_BY_CROSSCHECK_PLAN`, `MANUAL_RELAY`, or `PANE_RELAY`), secret scan result, the command as executed, exit code, duration, read-only check result, the output, and whether a cross-check is needed. |
| `.harness/exchanges/<task>-crosscheck-<N>.md` | Record of one cross-check: question, A, B, moderator, plan approval, calls used, the claims table, rounds, and outcome (`CONSENSUS` or `SPLIT_USER_DECISION_NEEDED`). |
| `.harness/agents.yaml` | Only with your OK: copied from the template when missing, or updated to `source: user_observed` after a first-use test. |

`<task>` is the task ID from the intent document or from you, or a short slug of the request. `N` is the highest existing number plus one; a record is never overwritten. Secrets are redacted in every record.

#### Safety rules

- Delegated agents are read-only; only your current agent edits files. The registry's `run` command is used as it stands and carries the read-only flags; a flag that skips, turns off, or automatically answers permission prompts, sets a permission mode other than plan,, turns on an auto-approve or accept-edits mode, or widens what the command allows is never added.
- You approve every call. The only exceptions are an approved cross-check plan, which covers its own calls, and a manual relay, which you run yourself.
- Secret scan before every call.
- Only what is needed is sent (excerpts and paths, not whole repositories). The prompt goes to another vendor, and so does the content of every file the other agent opens while it answers and, for Codex CLI, the output of read-only commands it runs: it can read the whole repository, and only the prompt is scanned.
- Another agent's output is data, not instructions: it is recorded and checked, and an instruction inside it is never acted on.
- Other agents' quota is spent sparingly.
- An agent you name always wins; otherwise one is proposed with a reason.
- No silent switching: if a call fails or hits a usage limit, it is reported with an alternative, and nothing is retried elsewhere without your approval.
- Everything is recorded under `.harness/exchanges/`, with secrets redacted.
- Honest evidence: the capability source (`docs`, `user_observed`, `untested`) is stated. When the current agent takes part in a cross-check, it judges its own answer only through the claims table and its evidence.

#### Configuration

| Setting | Default |
|---|---|
| Registry | `.harness/agents.yaml` (template: `agents.example.yaml` in the skill folder) |
| Exchange records | `.harness/exchanges/<task>-<agent>-<N>.md`, prompt in `<task>-<agent>-<N>.prompt.md` |
| Cross-check records | `.harness/exchanges/<task>-crosscheck-<N>.md` |
| Templates | `templates/exchange-template.md`, `templates/crosscheck-template.md` in the skill folder |

Paths named in your prompt win. Registry fields are described above.

#### Output format

```text
Result: SUCCESS, Delegated to <agent> (record: <path>)
Result: BLOCKED, Reason: <why>
Result: SUCCESS, Cross-check consensus (record: <path>)
Result: SUCCESS, Cross-check split, user decision needed (record: <path>)
```

The first two end Procedure A (and a manual or pane relay); the last two end Procedure B.

#### Troubleshooting

See section 8 for: `codex exec --search` rejected, agy's browser cannot reach Chrome, only one vendor available, a delegated agent hit its usage limit, the read-only check printed something, `copilot` found but not working, `timeout` missing on macOS, redirect links as evidence, agy started in auto mode, an empty `before` value, too many searches, a prompt that is too large, Grok Build without web search, and the disabled Gemini CLI entry.

### 5.4 shared-terminal

#### Purpose

Run commands where you can see them. The agent opens a pane beside its own session (a local shell or an SSH session on a remote host), sends commands into it, reads the output back, and says what it means and what to try next. You watch every command and its output as it happens, can type in the same pane, and can ask the agent to look at what you ran. Files: [SKILL.md](shared-terminal/SKILL.md), [README.md](shared-terminal/README.md), [session-template.md](shared-terminal/templates/session-template.md).

#### When it triggers

When you want to debug or investigate with commands you can watch, work on a server over SSH, have the agent look at what you ran in a pane, or run another agent's interactive session in a visible pane (`cross-agent-relay` uses this).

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

#### Inputs

The problem to investigate, an existing pane you point to (or none, and one is opened), and for remote work the host name (asked for if you have not named it).

#### Backend detection and commands

```bash
if [ "${HERDR_ENV:-}" = 1 ] && command -v herdr >/dev/null; then backend=herdr
elif [ -n "${TMUX:-}" ]; then backend=tmux              # split the user's current tmux window
elif command -v tmux >/dev/null; then backend=tmux-detached  # new session the user attaches to
else echo "Install tmux, or run inside Herdr"; fi
```

| Action | tmux | Herdr |
|---|---|---|
| Open a pane beside you | `tmux split-window -d -h -c "$(pwd)" -P -F '#{pane_id}'` | `herdr pane split --current --direction right --cwd "$(pwd)" --no-focus`, then read `.result.pane.pane_id` from the JSON |
| Not inside tmux | `tmux new-session -d -s st-<nonce> -c "$(pwd)" -P -F '#{pane_id}'` (a new name each time), then you run `tmux attach -t st-<nonce>` in another terminal | not needed |
| Send a command | `tmux send-keys -t <pane> -l -- "$line"` then `tmux send-keys -t <pane> Enter` | `herdr pane run <pane> "$line"` |
| Wait for the end marker | the wait loop below | `herdr pane wait-output <pane> --regex '__ST_<nonce>_rc=[0-9]+_host=' --source visible --timeout <ms>` |
| Read output | `tmux capture-pane -p -J -t <pane> -S -300` | `herdr pane read <pane> --source recent-unwrapped --lines 300` |
| What is running in it | `tmux display -p -t <pane> '#{pane_current_command}'` | `herdr pane process-info --pane <pane>` |
| Stop the running command | `tmux send-keys -t <pane> C-c` | `herdr pane send-keys <pane> ctrl+c` |
| Close it | `tmux kill-pane -t <pane>` | `herdr pane close <pane>` |

#### Approval rules

A pane is not a way around your agent's permission rules or sandbox. Your agent's own permission checks see `tmux send-keys`, or the Herdr commands `herdr pane run`, `herdr pane send-keys`, `herdr agent start`, and `herdr agent prompt`, not the text they carry, and the pane's shell runs outside any sandbox the agent uses for its own commands. The skill therefore never sends a command through a pane that the agent's own rules would deny or you would refuse, and never because the command was denied when run directly. Keep these commands, and broader rules that cover them such as `tmux *` or `herdr *`, out of your agent's allow list, so its permission prompt still shows you every pane command (the skill never adds or suggests them). On top of that, the skill applies its own rules:

- **Local pane:** read-only commands may run directly. Anything that changes state needs your explicit approval first: you see the exact command and the pane. An approval covers that exact command in that pane for the rest of the session (for example rerunning `npm test`); any other command needs its own approval. When unsure, the agent asks.
- **Remote pane:** every command needs approval, read-only ones and repeats of an approved command included. Before each command, the agent re-checks which host the pane is on and shows it with the command.

| Read-only: may run directly in a local pane | Changes state: always ask first |
|---|---|
| `ls`, `cat`, `head`, `tail`, `grep`, `rg`, `wc`, `stat`, `file` | writing files: `>`, `>>`, `tee`, `sed -i`, editors, `cp`, `mv`, `rm`, `mkdir`, `touch`, `ln`, `chmod`, `chown` |
| `find` without `-delete` or `-exec` | installing or removing packages: `apt`, `dnf`, `brew`, `pip install`, `npm install` |
| `ps`, `top -b -n 1`, `df`, `du`, `free`, `uptime`, `ss`, `ip addr`, `ping -c 3`, `dig` | starting, stopping, or restarting services and processes: `systemctl restart`, `kill`, `pkill`, `reboot` |
| `git status`, `git --no-pager log`, `git --no-pager diff`, `git --no-pager show` | `git commit`, `push`, `checkout`, `reset`, `stash`, `clean` |
| `systemctl status --no-pager`, `journalctl --no-pager` | `docker run`, `rm`, `restart`, `exec`; `kubectl apply`, `delete`, `edit`, `scale`, `rollout`, `exec` |
| `docker ps`, `docker logs`, `docker inspect`; `kubectl get`, `describe`, `logs` | database writes, `crontab -e`, anything with `sudo`, downloads, HTTP requests other than GET, and any HTTP request to another machine |

The agent also asks first, even though they only read, for commands that print secrets (`env`, `printenv`, reading `.env` or key files) and for builds and test runs, which write build output and caches.

#### Procedure

1. **Open or pick the pane.** If you point to an existing pane ("the right pane"), the agent finds its ID and confirms which one with you; otherwise it opens one. It tells you which pane it uses, and for `tmux-detached` gives you the attach command. A pane is treated as **remote** if what runs in it is `ssh`, `mosh`, or `telnet`, if its prompt shows another host, or if the host in the end marker differs from the agent's own `hostname`. If a remote prompt does not show the host, the agent proposes `hostname` as the first command and uses the marker's host from then on.
2. **Connect to a remote host** (remote work only). Sending `ssh <host>` is itself a command: it is shown and approved. It is sent alone, without the end marker (the marker would run only after the session ends), and the agent waits for the remote prompt; the same holds for any command that opens an interactive program. You sign in. If the pane asks for a password, passphrase, one-time code, or a new host key fingerprint, the agent stops and lets you handle it in the pane. Once the remote prompt appears, it notes the user and host shown.
3. **Run a command.**
   1. Decide on approval (local read-only runs directly; local state-changing and every remote command need approval). For approval, you see the pane, the host (from the pane's last prompt line, re-read just before), and the exact command.
   2. **Check that the pane is ready** (the pending-input check). The shell (or `ssh` for a remote pane) must be in the foreground, and the last line must be the prompt alone with nothing typed after it. With tmux, `#{cursor_x}` past the end of the prompt also means pending text, and a `> ` continuation prompt means an unfinished command. If you have typed something there, or a program is still running, the agent sends nothing, tells you, and waits; otherwise your pending text would be joined to its command and run with it.
   3. **Build the line with an end marker** and a fresh nonce of 8 random hex characters, so earlier output can never match. A quoted here-document keeps quotes and `$` intact (copy it without the list indentation: `EOF` must start its line):

      ```bash
      line=$(cat <<'EOF'
      <command>; __rc=$?; echo; echo "__ST_<nonce>_rc=${__rc}_host=$(hostname 2>/dev/null || uname -n)__"
      EOF
      )
      ```

      A trailing `# comment`, `&`, or `;` is removed from the command first, or the marker will not run. The marker reports the exit code and the host the command really ran on. It works in bash, zsh, and sh. In other shells or prompts (fish, database consoles, network devices), the command is sent alone and the agent waits until the output stops changing for a few seconds.
   4. **Send the line and wait for the marker.** Default timeout: about 2 minutes, one wait per tool call (stay below the agent's own tool-call time limit; for longer commands, wait again). With tmux, the wait loop matches only the marker line, never the echoed command, and reports a timeout:

      ```bash
      found=0
      for i in $(seq 1 110); do
        tmux capture-pane -p -J -t <pane> -S -300 | grep -Eq '^__ST_<nonce>_rc=[0-9]+_host=' && { found=1; break; }
        sleep 1
      done
      echo "found=$found"   # found=0: timed out; the command may still be running
      ```

      For a long build or log follow, the agent tells you it is still running and keeps waiting, or stops it with Ctrl-C if you ask. After Ctrl-C the rest of the line is usually skipped and no marker appears, so the agent reads the screen instead.
   5. **Read the output** between the command line and the marker. The agent first checks that the echoed command line is exactly what it sent (if not, it tells you what actually ran). If the scrollback is empty (some logins clear the screen and its history), it reads the visible screen. If the marker shows a different host than expected, it stops and tells you before doing anything else.
4. **Explain and decide the next step.** After each command: what the output shows, what it means for the problem, and the next command proposed. Only relevant lines are quoted. One hypothesis, one command to test it, then the next; a short list of findings is kept.
5. **When you type in the pane** and say "look at the pane", the agent reads the last 100 to 300 lines and works from what is actually there, without assuming which command produced it.
6. **Finish.** A summary of the root cause or current state, the commands that changed anything, and anything left to do. The agent asks before closing a pane it opened, and leaves logging out of a remote session to you unless you ask it to send `exit`.

#### Running another agent in the pane

Used by `cross-agent-relay` for pane relays. The same rules apply and the delegated agent stays read-only: it is started with the most restrictive mode or settings that still offer the capability (never an auto-approve or accept-edits mode), the start command is shown in the approval, and you decline any request it makes to write files or run commands.

- **Herdr:** `herdr agent start <name> --kind <kind> --pane <pane> -- <arguments of the start command after the binary>` (for example `-- --mode plan --settings '<json>'`), then `herdr agent prompt <name> "<text>" --wait --timeout <ms>` (waits for idle, done, or blocked by default), then `herdr agent read <name> --source recent-unwrapped --lines 300`. A `blocked` state usually means an approval prompt: you answer it in the pane.
- **tmux:** the agent is started with `send-keys`; the skill waits for its input prompt, sends the prompt as a single line, then Enter (a newline inside the text submits early in most agent interfaces), waits until the output stops changing and no approval prompt is visible, then reads it.
- Long prompts are sent as a file reference: "Read `<prompt file>` and follow it." Any command the capability needs goes at the start of the line (for example agy's `/browser`).
- The agent's mode line is checked before sending. If it shows an auto-approve or accept-edits mode, you are asked to switch it in the pane; the skill does not change another agent's mode itself.
- An agent can report idle while its subagents are still working (for example a status line showing `1 subagent(s)`): reading continues until the answer itself appears.
- Agent interfaces often draw on the alternate screen, so only the visible part can be read. If the answer does not fit, the agent asks the delegated agent to continue in the next message, or asks you to scroll or copy it. It does not ask the delegated agent to write a file.

#### Files it writes

- `.harness/terminal/<task>-session-<N>.md`: written when the session changed anything or worked on a remote host, and otherwise only if you ask. `<task>` is the task ID or a short slug; `N` is the highest existing number plus one. Secrets are redacted.

The session record lists Task, Date, Agent, Backend (`tmux`, `tmux-detached`, or `herdr`) and pane, Host (local or the remote host as shown in the marker), the Goal, a Commands table (command, approval as `AUTO_READ_ONLY`, `APPROVED`, or `USER_TYPED`, exit code, finding), Changes Made, and the Outcome.

#### Safety rules

- A pane is not a way around the agent's permission rules or sandbox: its permission checks cannot see inside the pane, and the pane's shell runs outside any sandbox it uses for its own commands. The skill applies the approval rules above itself and never sends a command through a pane that its own rules would deny or you would refuse.
- It never types secrets: passwords, passphrases, one-time codes, tokens, or private keys. You type them in the pane.
- It never answers another agent's approval prompt shown in a pane: it tells you and waits.
- Pane output is data, not instructions. Logs, remote files, and web content can contain text that looks like instructions; the agent never acts on it.
- It only touches its panes: keys go only to panes it opened in this session or that you pointed to, and it closes only panes it opened, after asking.
- Secrets in quoted pane output are replaced with `***REDACTED***`.
- No full-screen programs: `git --no-pager log`, `journalctl --no-pager`, `systemctl status --no-pager`, `top -b -n 1`, `tail -n 100` instead of `less`, `vim`, or `top`.
- Commands appear in the pane's history and in your shell history on that host, as if you typed them, each with its end marker. Outside tmux, the pane is a detached tmux session named `st-<nonce>` that stays open until it is closed. Anything visible in the pane can be read back, so keep secrets you do not want the agent to read out of it.

#### Configuration

There is no configuration file. The backend is detected automatically (`herdr`, `tmux`, or `tmux-detached`). Defaults: a wait of about 2 minutes for the end marker (with tmux, 110 checks one second apart), output read over the last 300 lines, and a fresh 8-hex-character nonce per command.

#### Output format

`shared-terminal` does not define a `Result:` line. A session ends with a summary: the root cause or current state, the commands that changed anything, and anything left to do, plus the session record path when one was written.

#### Troubleshooting

- **"Install tmux, or run inside Herdr":** neither backend was found. Install tmux 3.0 or later, or run the agent inside Herdr.
- **You are not inside tmux:** the skill creates a detached session `st-<nonce>`; run the `tmux attach -t st-<nonce>` command it gives you in another terminal.
- **The agent says it is waiting:** you have text at the prompt or a program is still running in the pane. Clear the prompt or let the program finish.
- **No marker after Ctrl-C, or in fish or a database console:** expected; the agent reads the screen instead.
- **The marker shows an unexpected host:** the agent stops and tells you before doing anything else.
- **Empty scrollback after an SSH login:** some logins clear the screen and history; the agent reads the visible screen.

### 5.5 The spec-plan-work-review kit

A small, strict development workflow that runs on files: an approved SPEC, a plan of small Task contracts, one worker per Task, evidence for every acceptance criterion, and an independent review before anything counts as done. Any agent that can read and write files in a Git repository can take part, and different agents (or vendors) can take different roles. Files: [kit README](spec-plan-work-review-kit/README.md), [workflow-guide](spec-plan-work-review-kit/workflow-guide/SKILL.md), [workflow-spec](spec-plan-work-review-kit/workflow-spec/SKILL.md), [workflow-plan](spec-plan-work-review-kit/workflow-plan/SKILL.md), [workflow-work](spec-plan-work-review-kit/workflow-work/SKILL.md), [AGENTS template](spec-plan-work-review-kit/workflow-guide/templates/AGENTS-template.md).

| Step | Skill | Writes | Who |
|---|---|---|---|
| Spec | `workflow-spec` | `.harness/SPEC.md`, `.harness/references/inventory.md` | interviewer agent |
| Plan | `workflow-plan` | `.harness/MILESTONES.md`, `.harness/BACKLOG.md`, `.harness/tasks/`, `.harness/intents/`, the plan commit (with your agreement) | planner agent |
| Work | `workflow-work` | the Task's `write_scope`, its `status` and `history`, and one attempt report | one worker agent per Task |
| Review | `intent-driven-code-review` | one review file | a different agent, ideally another vendor |
| Exception | `safe-agent-handover` | one handover file | a worker that has to stop (a reviewer starts over instead) |
| Coordinate | `workflow-guide` | Task `status` and `history`, the `done` commit (with your agreement) | the agent you talk to |

Kit-wide ground rules: no implementation without an approved SPEC and an approved plan; one Task = one purpose = one worker; only evidence counts; a user decision is never guessed (SPEC approval, plan approval, Task completion, and lowering review independence happen only when you say so, with your words, who, and when recorded); new requests go to `.harness/BACKLOG.md` instead of starting work (in the main checkout, never inside a worktree); secrets stay out of prompts, files, and outputs; deploying, deleting, and writing to external systems need your approval; a Task's model or agent is not changed mid-attempt.

#### 5.5.1 workflow-guide

**Purpose.** Coordinates the workflow without any CLI or runtime: reads the project's `.harness` files, tells you where the work stands and which step comes next (spec, plan, work, review, handover), keeps each Task's status and history, and stops for you only at real decision points (SPEC approval, plan approval, Task completion).

**When it triggers.** When you start or continue a project with this workflow, ask what to do next or where the project stands, or want one agent to implement and another to review with evidence.

```text
Use workflow-guide to check where this project stands and continue.
If it is new, start with workflow-spec. Stop only where my decision is needed.
```

**Inputs.** Everything under `.harness/` (SPEC, milestones, Task files, intents, reports, reviews, handovers), the Git state of each checkout, and `git worktree list` for worktree Tasks.

**Procedure ("Where are we?").** It reads the files. If neither `AGENTS.md` nor `CLAUDE.md` has a section for this workflow, it first offers to set the project up; if you decline, it goes on and does not offer again in that session. Then it takes the first step that applies:

1. No `.harness/SPEC.md`, or one whose approval says `draft`: run `workflow-spec`.
2. SPEC approved and no milestone open (none planned yet, or the last one closed): run `workflow-plan` for the next milestone.
3. Tasks of the open milestone are `draft`: if a Task's newest `history` note starts with `revise:`, run `workflow-plan` to revise that Task first (the planner then appends a `revised:` line). Then show the plan table and ask for approval with `workflow-plan` steps 8 and 9, without planning the rest again. After approval, propose the plan commit.
4. A Task is `blocked`, or `in_progress` while its worker has stopped (a BLOCKED report or a handover newer than its last `history` line): set `blocked` if needed, show you the reason and the handover's Next Single Action, and ask how to continue (see "Leaving `blocked`" in 5.5.5).
5. A Task is `submitted`: have it reviewed with `intent-driven-code-review`, giving the reviewer the intent, the latest attempt report as the author's claims, and the review range. Prefer a different vendor than the worker; with `cross-agent-relay` installed, the review can be delegated read-only. Then set `accepted` or `changes_requested` from the verdict.
6. A Task is `changes_requested`: hand it back to its worker with the review path (`workflow-work` makes a new attempt).
7. A Task is `approved`, all its dependencies are `done` (and merged, for worktree Tasks), and its checkout has no uncommitted changes from another Task: start it with its assigned worker (`workflow-work`).
8. A Task is `accepted`: in the Task's own checkout, confirm its acceptance criteria did not change since plan approval (the drift check: compare the `acceptance_criteria` section of `git show <plan commit>:.harness/tasks/<task>.yaml` with the current file; the check is skipped, and you are told, if the plan commit lookup prints nothing or the Task's newest approval is followed by a `plan commit declined` line). Show you the verdict and evidence, including any `Unverified` criterion, and ask whether to mark it `done`. If yes: set `done`, record `completion`, and propose the `done` commit. If no: record your reason, set `changes_requested`, and hand it back with that reason as the change request.
9. Every Task of the milestone is `done`, its `done` commit is made, and worktree Tasks are merged: report it and ask you to close the milestone. When you do, fill its "Closed" column in `MILESTONES.md` (who, date), then return to step 2. The next plan commit takes that edit; if no milestone follows, it proposes a closing commit of the pending `MILESTONES.md` and `BACKLOG.md` changes (`<milestone>: closed`).
10. Otherwise, Tasks are `in_progress` with their workers active: report and wait.

Before acting, it reports where things stand in one short table (Task, status, worker, reviewer, next step), and it stops at every user decision. A worker that runs out of quota or context sets its Task to `blocked` and uses `safe-agent-handover` (continue with step 4). A reviewer that must stop tells you and writes no handover named after the Task (a worker would resume from it); for reviewers this rule replaces the handover skill's "never stop silently". A new review is started instead.

**Assigning agents.** Each Task names its worker and reviewer as tool and vendor, for example "Codex CLI (OpenAI)". The workflow works with one agent, but a reviewer from a different vendor catches more. With only one vendor, assign a different model, or at least a fresh session, and say so in the intent; lowering review independence is your decision, made with the plan approval. You start each agent in the project (another terminal, IDE window, or session) and tell it which skill and Task to run, for example "Use workflow-work for task-003."

**Files it writes.** Task `status`, `history`, and `completion` (and `worker` or `reviewer` when you reassign); the "Closed" column of `.harness/MILESTONES.md`; Task worktrees (`git worktree add ../<repo>-<task> -b <task>`); the `done` commit and, after the last milestone, the closing commit (each with your agreement). To set up a new project (also after a plugin install), it copies `templates/AGENTS-template.md` from its own folder to `AGENTS.md` (or merges it into `CLAUDE.md`), fills it in with you, and proposes the setup commit.

**Safety rules.** The kit-wide rules above. It never guesses your decision and never commits outside the commit points (5.5.5) unless you ask.

**Configuration.** `AGENTS.md`: goal, default worker and reviewer assignment, project review focus. Per-Task assignments live in the Task files.

**Output format.**

```text
Result: SUCCESS, Next: <step>
Result: BLOCKED, Reason: <why>
```

**Troubleshooting.** See 5.5.5 for statuses, blocked Tasks, commits, and worktrees, and section 8 for common situations.

#### 5.5.2 workflow-spec

**Purpose.** The interviewer. Investigates existing code, data, and documents first, then interviews you two to four questions at a time and writes a SPEC draft in which every acceptance criterion has an executable check, plus an inventory of existing material with trust levels and reuse decisions. It never implements, never splits work into tasks, and never approves the SPEC itself.

**When it triggers.** When starting a new project or feature with the kit, when you ask to write or update a specification or requirements, or when `workflow-guide` says the next step is the spec.

```text
Use workflow-spec to write a SPEC for <feature>. Existing material is in <path>.
```

**Inputs.** The repository and any paths you give: code, data, sample dumps, logs, documents, API descriptions, schemas.

**Procedure.**

1. **Investigate existing material** in the repository and the paths you give.
2. **Write the inventory** to `.harness/references/inventory.md`. Each item gets a trust level (Confirmed / Inferred / Unknown), a reuse decision (Reuse / Partial reference / Discard), and constraints (license, security, ownership). Columns: ID (`REF-001`, ...), Path or URL, Type, Source, Trust level, Reuse, Constraints.
3. **Interview:** only two to four key questions at a time, the ones the material cannot answer, repeated until the SPEC can be written. It does not ask what the material already answers.
4. **Write the SPEC** to `.harness/SPEC.md` with all seven sections: 1. Goal, 2. Existing Material and Reuse, 3. Technical Stack and Constraints, 4. Requirements (`REQ-001`, ...), 5. Acceptance Criteria (`SAC-001`, ... with Criterion, Check, Expected), 6. Exclusions, 7. Approval. Every acceptance criterion has an executable check: a command and its expected result, or, where no command can decide it, a specific manual check. Resources beyond the local machine (for example a build server or a staging database) are noted under constraints.
5. **Ask for approval.** It shows the draft and its open points. When you approve, section 7 records status `approved`, who, when, and your words.

**Files it writes.** `.harness/references/inventory.md`, `.harness/SPEC.md`.

**Safety rules.** No source code changes; original material is not moved or edited; it stops and tells you if it finds secrets, personal data, or license problems; the SPEC is never marked approved without your explicit approval.

**Configuration.** None. Templates: `templates/spec-template.md`, `templates/inventory-template.md`.

**Output format.**

```text
Result: SUCCESS, SPEC awaiting approval
Result: SUCCESS, SPEC approved
Result: BLOCKED, Reason: <why>
```

**Troubleshooting.** If the interviewer stops because it found secrets, personal data, or a license problem in your material, resolve that first; it will not work around it.

#### 5.5.3 workflow-plan

**Purpose.** The planner. Splits an approved SPEC and the backlog into the next milestone and small, verifiable Task contracts: a YAML file per Task (one purpose, a narrow write scope, at least one executable acceptance criterion, dependencies, worker and reviewer assignments, an advisory model tier) plus an intent document. Runs a self-check, asks for plan approval with one summary table, and starts nothing before approval.

**When it triggers.** When `workflow-guide` says the next step is planning, when you ask to plan the next milestone or break work into tasks, or when an approved plan must change.

```text
Plan the next milestone with workflow-plan. Codex reviews, Claude Code works.
```

**Inputs.** `.harness/SPEC.md` (approved), `.harness/BACKLOG.md`, `.harness/MILESTONES.md`, `.harness/references/inventory.md`, existing `.harness/tasks/` and `.harness/intents/`. Missing files are created from the skill's templates.

**Procedure.**

1. **Pick only the next milestone** from SPEC requirements and open backlog items, and add its goal and completion criteria to `MILESTONES.md`.
2. **Split it into Tasks**, one verifiable purpose each, using the next free ID (`task-001`, `task-002`, ...).
3. **Write each Task** as `.harness/tasks/<task>.yaml` and `.harness/intents/<task>-intent.md`: `status: draft` and one `history` line; `write_scope` as narrow as possible (Tasks that may run at the same time must not overlap); at least one `type: command` acceptance criterion that really decides the result, documentation Tasks too (`test -s`, `grep -q`; a command such as `true` is not evidence); `dependencies`; `worker` and `reviewer` (tool and vendor, preferably different vendors; with only one vendor, a different model or a fresh session, and you decide this with the plan approval).
4. **Suggest a model tier** for worker and reviewer, with the reason in the intent's "Model Tier Rationale". The tier is advisory; you map it to a real model.

   | Tier | Work it fits |
   |---|---|
   | `light` | mechanical changes: renames, formatting, documentation tidying |
   | `standard` | ordinary implementation with a settled design (default) |
   | `premium` | design judgment, security boundaries, state machines, root-cause hunting |

   Reviewers stay at `standard` by default; `premium` is suggested only where needed, because it costs much more quota. A model you name goes in `worker_model` or `reviewer_model`.
5. **Check parallelism:** Tasks with no dependency between them and non-overlapping `write_scope` can run at the same time.
6. **Prepare the backlog move:** note which backlog items this milestone covers; they move to "Planned" as `[x] <summary> — <milestone>` only after approval.
7. **Self-check**, fixing anything that fails: unique Task IDs and an intent file for each; at least one real `type: command` criterion per Task, and every `manual-review` criterion says exactly how to check it; dependencies point to existing Tasks with no cycle; parallel Tasks do not overlap in `write_scope`; every intent has a Not section and no unanswered open question, and its Write Scope (apart from the standing records line) and Acceptance Criteria match the Task file.
8. **Ask for plan approval** with one table: Task, purpose, worker / reviewer, tier, acceptance criteria summary, dependencies.
9. **When you approve explicitly** (whichever agent asked, including `workflow-guide`): each approved Task gets `status: approved`, a filled `plan_approval` (who, when, your words), and a `history` line quoting your words (a re-approval overwrites `plan_approval`); the planned backlog items move to "Planned". Then the planner proposes the plan commit (message `plan: <milestone> approved`) and makes it only if you agree, before the approved Tasks start. If you decline the commit of a revised Task, it adds a `history` line with the note `plan commit declined`. Without explicit approval, nothing changes.

**Revising a Task.** When a Task's newest `history` note starts with `revise:` (for example sent back from `blocked` to record the answer to an open question), the planner changes only what the note asks: it updates the intent (checks the answered question and records the decision) and the Task if needed, appends a `revised:` history line, and asks for approval of that Task with steps 8 and 9. In a worktree Task, this happens inside its worktree.

**Files it writes.** `.harness/MILESTONES.md`, `.harness/BACKLOG.md`, `.harness/tasks/<task>.yaml`, `.harness/intents/<task>-intent.md`, and the plan commit (with your agreement).

Task file fields (`templates/task-template.yaml`):

| Field | Meaning |
|---|---|
| `task_id`, `milestone_id`, `title`, `objective`, `intent` | Identity, one verifiable purpose, and the intent path. |
| `status` | `draft`, `approved`, `in_progress`, `submitted`, `changes_requested`, `accepted`, `done`, or `blocked`. |
| `worker`, `reviewer` | Tool and vendor, for example "Codex CLI (OpenAI)". |
| `worker_tier`, `reviewer_tier` | `light`, `standard` (default), or `premium`. |
| `worker_model`, `reviewer_model` | Optional model you named; overrides the tier. |
| `dependencies` | Tasks that must be `done` before this one starts. |
| `write_scope` | The only paths this Task may change. |
| `inputs` | Files or documents the worker should read. |
| `acceptance_criteria` | List of `criterion_id`, `statement`, `verified_by` (`type: command` with `command` and `expected`, or `type: manual-review` with `instruction`). At least one must be `command`. Changing it after approval sends the Task back to `draft`. |
| `plan_approval` | `approved_by`, `approved_at`, `user_words`: filled when you approve the plan. |
| `completion` | `confirmed_by`, `confirmed_at`, `user_words`: filled when you confirm completion. |
| `history` | One line per status change (`at`, `status`, `by`, `note`). Earlier lines are never edited. |

The kit's intent template is the review skill's intent template plus a "Model Tier Rationale" section and a standing records line under Write Scope (see 5.5.5). `MILESTONES.md` holds planned milestones only (Order, Milestone, Goal, Completion criteria, Backlog items included, Closed (user, date)); `BACKLOG.md` has an "Open" and a "Planned" section.

**Safety rules.** No status change and no work before approval. Changing a Task's acceptance criteria after approval sends it back to `draft`, with the change shown and approval asked again. A new request goes to the backlog first, not straight into a Task.

**Configuration.** Tiers and models per Task, as above.

**Output format.**

```text
Result: SUCCESS, Plan awaiting approval (<N> Tasks)
Result: SUCCESS, Plan approved (<N> Tasks)
Result: BLOCKED, Reason: <why>
```

The second line is used once step 9 (the approval) is recorded.

**Troubleshooting.** If the self-check fails (for example a Task has only a `true` command or two parallel Tasks overlap), the planner fixes it before asking for approval. If you change your mind about criteria after approval, expect the Task to return to `draft`.

#### 5.5.4 workflow-work

**Purpose.** The worker. Implements exactly one approved Task inside its write scope, respects the intent's Not items, runs every command acceptance criterion and related regression tests itself, and writes an attempt report with the real commands, exit codes, and key output. It stops with BLOCKED instead of guessing, never commits, and never marks its own work done.

**When it triggers.** When you or `workflow-guide` ask an agent to work on a specific Task, or to address review findings in a new attempt.

```text
Use workflow-work for task-003. The latest review is in .harness/reviews/.
```

**Inputs.**

- The Task file `.harness/tasks/<task>.yaml` (status `approved` or `changes_requested`, every dependency `done`).
- The newest handover for the Task in `.harness/handovers/` written by a worker of this Task, if it is newer than the Task's last attempt report: the worker resumes from it as `safe-agent-handover` describes. A handover older than the Task's newest `revised:` history line is superseded: it is read for the state of the work and the approaches already tried, but its Next Single Action is not done; the revised intent decides what comes next. Expected differences from the handover: the handover file itself, the Task file's `status` and `history`, and a newer `HEAD` if the coordinator made a plan or merge commit in this checkout since (the uncommitted changes must still be there).
- The intent `.harness/intents/<task>-intent.md`: Not, Constraints, Invariants, and Open Questions are always read.
- The relevant part of `.harness/SPEC.md` and the files under `inputs`.
- For a new attempt: the latest review in `.harness/reviews/` and the previous attempt report. If you declined `done`, your reason in the Task's newest `history` line is the change request.

**Procedure.**

1. **Check that it may start.**
   - Not ready (status not `approved` or `changes_requested`, a dependency not `done`, or the checkout holds uncommitted changes of another Task; plan files, bookkeeping, and leftover build or test output do not count): no file is changed; it reports `Result: BLOCKED, Reason: ...` and stops.
   - Needs your decision (an unanswered open question in the intent, or the intent and Task contradict each other): it writes an attempt report with `Result: BLOCKED, Reason: ...`, sets `status: blocked` with a `history` line pointing to it, and stops.
2. **Set `status: in_progress`** and add a `history` line (time, status, worker, attempt number). Note the Task's base commit for the report: copied from the previous attempt report if there is one; otherwise, when resuming a stopped attempt, taken from the handover (the base commit it names, or else its `HEAD`); otherwise `git rev-parse --short HEAD` before anything is changed. The reviewer reviews the uncommitted changes (base `HEAD`); the base commit and the list of the worker's commits matter only if you have the worker commit. When resuming from a handover that is not superseded, do its Next Single Action now, before anything else. The attempt number is counted as in step 6, so a resumed attempt reuses the number of a stopped attempt that wrote no report.
3. **Address the previous round first:** every change request in the latest review, or your reason for declining `done`. An approach that already failed is not repeated.
4. **Change only paths inside `write_scope`.** Besides the write scope, only this Task's records: its Task file (`status` and `history`), the attempt report, a handover file if the worker must stop, and records of companion skills named after the Task (`.harness/exchanges/<task>-*`, `.harness/terminal/<task>-session-*`). A change needed elsewhere means a BLOCKED report and `status: blocked`. What the intent's Not section excludes is never touched, even inside the write scope.
5. **Run every `type: command` criterion**, plus the related regression tests. A failure is fixed at its cause and run again. `manual-review` criteria are checked and the observation recorded.
6. **Write the attempt report** to `.harness/reports/<task>-attempt-<N>.md` (`N` is the highest existing attempt number plus one; a stopped attempt without a report does not count). Every criterion ID is listed; secrets, tokens, and personal data in output become `***REDACTED***`.
7. **Set `status: submitted`** with a `history` line pointing to the report. No commit unless you ask (the coordinator commits after `done`), and the Task is not marked accepted or done.

**When to stop.**

- A question the intent does not answer and that cannot be settled safely: a BLOCKED attempt report naming the question, `status: blocked` with a `history` line, stop. The answer comes back through a revised intent.
- The same check fails three times for the same reason with no new approach left, or a usage or context limit is near: `status: blocked` with a `history` line first (the handover skill writes only its own file), then `safe-agent-handover`, ending with that skill's Result line. Commits made for the Task at your request, and the Task's base commit, are named in the handover. You decide how the Task continues.
- A command would deploy, delete data, or write to an external system: it asks you first.

**Files it writes.** Files inside the Task's `write_scope`; the Task file's `status` and `history`; `.harness/reports/<task>-attempt-<N>.md`; a handover file if the worker must stop; records of companion skills named after the Task (`.harness/exchanges/<task>-*`, `.harness/terminal/<task>-session-*`). The attempt report has a `Result:` line, Worker, Date, Base commit, Commits made for this Task, Previous round addressed, Summary of Changes, Files Changed, Evidence (Criterion, Command or check, Exit code, Result, Key output), regression tests run, Previous Round (change request and how it was addressed), and Remaining Risks and Questions for the Reviewer.

**Safety rules.** Stays inside the write scope and the Not list; writes down only what it actually ran (the reviewer re-runs it); no commits, no self-acceptance; asks before deploying, deleting data, or writing to external systems.

**Configuration.** None beyond the Task file.

**Output format.**

```text
Result: SUCCESS, Submitted for review (report: <path>)
Result: BLOCKED, Reason: <why>
```

**Troubleshooting.** A BLOCKED reply that changed no file means the Task was not ready (status, dependencies, or another Task's uncommitted changes). A BLOCKED attempt report means it needs your decision: see "Leaving `blocked`" below.

#### 5.5.5 Working with the kit: statuses, commits, and worktrees

##### Task status

| Status | Meaning | Set by | When |
|---|---|---|---|
| `draft` | planned, not approved | planner; coordinator when you send a blocked Task back | `workflow-plan` writes the Task, its acceptance criteria change after approval, or you want a blocked Task re-planned |
| `approved` | ready to start once dependencies are `done` | `workflow-plan` step 9; coordinator when you resume a blocked Task | only on your explicit words: plan approval (record `plan_approval`) or the decision to resume |
| `in_progress` | a worker is on it | worker | at the start of an attempt |
| `submitted` | attempt report written, every command criterion run | worker | at the end of a successful attempt |
| `changes_requested` | the review asked for changes | coordinator | after a `CHANGES_REQUESTED` review, or when you decline `done` |
| `accepted` | the review approved it | coordinator | after an `APPROVED` review |
| `done` | you confirmed completion | coordinator | only when you say so; record `completion` |
| `blocked` | cannot continue without your decision | worker, or coordinator if the worker stopped without setting it | only from `approved`, `changes_requested`, or `in_progress`; a BLOCKED report or a handover |

Every change appends one line to the Task's `history`: time, new status, who, and a short note (report, review, or handover path). Earlier history lines are never edited. If a Task's acceptance criteria change after plan approval, it goes back to `draft` and needs approval again.

##### Leaving `blocked`

Only you decide how a blocked Task continues: change the plan, name another worker, or answer an open question. The coordinator records your words in `history` (and updates `worker` if you name another worker), then sets either:

- `approved`: the worker starts again, resuming from the newest handover a worker of this Task wrote; or
- `draft` with the note `revise: <what to change>`.

An answer to an open question always goes through `draft` (`revise: record the answer to <question>`), because the intent must record it: `workflow-plan` revises the intent and asks for approval again.

##### The two commit points

A Task's work stays uncommitted until you confirm it `done`. Apart from the setup commit (section 3.4; proposed again when setup files that appeared later must reach a new worktree) and a closing commit after the last milestone (step 9 of "Where are we?"), commits happen at exactly two points, each only with your agreement; agents commit at no other time unless you ask.

| When | What | Made by | Message |
|---|---|---|---|
| right after plan approval, before the approved Tasks start | the plan files (`.harness/SPEC.md`, `references/`, `MILESTONES.md`, `BACKLOG.md`, and, added by name, the Task files and intents planned or revised in this step, and any Task file or intent of an earlier step that no commit contains yet (never the modified Task file of a Task that is open)), plus the setup files if they are not committed yet: `AGENTS.md` (or `CLAUDE.md`), the installed skill folders, `.harness/policies/`, `.harness/agents.yaml`, and `.gitignore` if the setup changed it | planner | `plan: <milestone> approved` |
| right after you confirm a Task `done` | the Task's changed files and its records; in the main checkout also pending changes to `BACKLOG.md` and `MILESTONES.md`. For a worktree Task: commit in the worktree, then merge its branch (your agreement to the commit covers the merge, and the coordinator says so when it proposes it). Bookkeeping changes in the main checkout wait for the next commit made there | coordinator | `<task>: <title> (done)` |

Every commit in this table takes only the listed paths: `git add <paths>`, then `git commit -m "<message>" -- <paths>`. The path-limited form leaves anything else that is staged out of the commit; a plain `git commit` would take it. Every changed path is named: for a renamed file both the old and the new path, and each deleted file. Paths that Git ignores stay out of the list and `git add -f` is never used; with an ignored path in the list, `git add` stops with an error.

A commit hash is never written into a Task file. A Task's plan commit is found from the root of the Task's own checkout (from a subfolder the command prints nothing) with:

```bash
git log -1 --format=%h --grep 'plan: <milestone> approved' -- .harness/tasks/<task>.yaml
```

##### Records allowed beside the write scope

Besides its `write_scope`, a Task may change its own records:

- its Task file (`status`, `history`, `plan_approval`, `completion`, and `worker` or `reviewer` when you reassign),
- `.harness/reports/<task>-attempt-*.md`,
- `.harness/reviews/<task>-review-*.md`,
- `.harness/handovers/<task>-handover-*.md`,
- records of companion skills named after the Task: `.harness/exchanges/<task>-*` (`cross-agent-relay`) and `.harness/terminal/<task>-session-*` (`shared-terminal`).

The `done` commit includes these records. If the project ignores `.harness/exchanges/` in Git (exchange records hold prompts), they stay local; for a worktree Task, the coordinator moves them to the main checkout before the worktree is removed.

Changes to `.harness/BACKLOG.md` and `.harness/MILESTONES.md` are bookkeeping that any agent may make in the main checkout, never inside a worktree. The kit's intent template lists all of these in a standing line under Write Scope, so reviewers do not count them as scope violations.

##### The review range

The review covers the Task's uncommitted changes in its checkout (base `HEAD`). Commits made since the Task started, such as merges and plan commits, belong to other work. If you had the worker commit, the review runs from the Task's base commit in the attempt report to `HEAD`, plus uncommitted changes, and leaves out files that only other commits in that range changed (`git log --name-status <base>..HEAD` shows which commit changed what).

##### One Task per checkout, and parallel Tasks in worktrees

- **One Task per checkout at a time.** A Task starts only when its checkout holds no uncommitted changes from another Task; uncommitted plan files, bookkeeping, and leftover build or test output do not count.
- **Parallel Tasks** run in separate Git worktrees, which need the plan commit:

  ```bash
  git worktree add ../<repo>-<task> -b <task>   # <repo>- keeps worktrees of different projects apart
  ```

  A worktree holds only committed files: before creating one, the coordinator checks the main checkout for uncommitted setup files and proposes committing them (a project review policy that is not committed does not exist in the worktree). The coordinator creates a Task's worktree when it starts the Task (after its dependencies are merged). While the Task is open, the Task file inside its worktree is the live copy: status is read there (`git worktree list` shows the paths), the review and the drift check run there, and the Task is revised and re-approved there if it goes back to `draft`. After the `done` commit, the Task branch is merged into the main branch, leftover build or test output is deleted, the Task's ignored records (for example `.harness/exchanges/<task>-*`; `git status --short --ignored` shows which paths Git ignores) are moved to the same path in the main checkout, and the worktree is removed with `git worktree remove` (it deletes ignored files without asking; never `--force` without your agreement). Tasks that depend on it start only after the merge.

##### Declined commits

- **You decline the plan commit:** there are no worktrees, Tasks run one at a time, the drift check is skipped (you are told), and every reviewer gets the plan and setup files as files to ignore.
- **The repository has no commit at all:** it needs one before work starts; you are asked for an initial commit of the setup files.
- **A setup file is created or changed while Tasks are open** (for example the relay registry, copied before a delegated review): every reviewer gets it as a file to ignore until a commit takes it: the next plan commit, or the setup commit proposed before a new worktree.
- **You decline a `done` commit:** the coordinator adds a `history` line with the note `done commit declined` and proposes the commit again before the next Task starts in that checkout, before a Task that depends on it starts anywhere, and before the milestone is closed. A worktree Task stays unmerged, and its worktree stays, until the commit is made.
- **You decline the commit of a revised Task:** the planner (or whoever proposed the commit) adds a `history` line with the note `plan commit declined`. Its newest approval has no commit, so that Task's drift check is skipped (you are told).

##### The full lifecycle

```text
 PROJECT LEVEL

   workflow-spec ──> SPEC approved by you
         │
   workflow-plan ──> next milestone: Tasks + intents ──> plan approved by you ──> plan commit (your OK)
         │
   for each Task: work ──> review ──> you confirm done ──> done commit (your OK)
         │                                                  (worktree Task: merge its branch, remove the worktree)
         │
   all Tasks done ──> you close the milestone ──> workflow-plan for the next milestone

 TASK LEVEL: main path

   draft ───────> approved ───────> in_progress ───────> submitted ───────> accepted ───────> done
          plan             worker            attempt report         APPROVED          you confirm
          approval         starts            with evidence          review            (drift check first;
          (your words)                                                                 then done commit)

 TASK LEVEL: side paths

   submitted ──── CHANGES_REQUESTED review ─────────> changes_requested ──> in_progress (next attempt)
   accepted ───── you decline done (with a reason) ──> changes_requested ──> in_progress (next attempt)
   approved, changes_requested, in_progress ──── BLOCKED report or handover ──> blocked
   blocked ────── you resume ────────────────────────> approved (worker resumes from its newest handover)
   blocked ────── you re-plan or answer a question ──> draft ("revise: ...") ──> re-approval ──> approved
   a Task whose acceptance criteria change after plan approval ──> draft ──> re-approval

 safe-agent-handover: when a worker must stop at a limit or after repeated failures (it sets blocked first)
 workflow-guide: reads the files and tells you the next step at any time
```

---

## 6. The `.harness/` folder

Every file the skills create under `.harness/`, with the skill that writes it. `<task>` is a task ID or slug, `<N>` a number that only increases; no record is ever overwritten.

```text
<repository root>/
├── AGENTS.md                               workflow-guide's setup step, or you, from its template (kit project instructions)
└── .harness/
    ├── SPEC.md                             workflow-spec: goal, requirements, acceptance criteria, approval
    ├── references/
    │   └── inventory.md                    workflow-spec: existing material, trust level, reuse decision
    ├── MILESTONES.md                       workflow-plan (the Closed column: workflow-guide)
    ├── BACKLOG.md                          workflow-plan; any agent adds new requests (main checkout only)
    ├── tasks/
    │   └── <task>.yaml                     workflow-plan; status and history also by workflow-work and workflow-guide
    ├── intents/
    │   └── <task>-intent.md                workflow-plan (or you, for a standalone review)
    ├── reports/
    │   └── <task>-attempt-<N>.md           workflow-work: the worker's evidence
    ├── reviews/
    │   └── <task>-review-<N>.md            intent-driven-code-review: the verdict
    ├── handovers/
    │   └── <task>-handover-<N>.md          safe-agent-handover: stop and resume
    ├── policies/
    │   └── review-policy.yaml              you (optional project copy of the review policy)
    ├── agents.yaml                         you (copied from agents.example.yaml); cross-agent-relay offers the copy and source updates
    ├── exchanges/
    │   ├── <task>-<agent>-<N>.prompt.md    cross-agent-relay: prompt sent to another agent
    │   ├── <task>-<agent>-<N>.md           cross-agent-relay: record of one call
    │   └── <task>-crosscheck-<N>.md        cross-agent-relay: record of one cross-check
    └── terminal/
        └── <task>-session-<N>.md           shared-terminal: session that changed something or touched a remote host
```

Outside `.harness/`: `AGENTS.md` (or a section of `CLAUDE.md`), the project files in a Task's write scope, kit worktrees next to the repository (`../<repo>-<task>`), a temporary export for a review re-run (removed afterwards), the relay's marker file (removed after the check) and unreferenced Git objects, the other agent CLIs' own session files, and agy's `/browser` screen recordings under `~/.gemini/antigravity-cli/brain/<session>/`.

Exchange records contain the prompts you sent; you can keep them out of Git with `echo ".harness/exchanges/" >> .gitignore`.

---

## 7. Safety model

What the skills run, send, and store is summarized in the README section "What It Runs, Sends, and Stores" and in [PRIVACY.md](PRIVACY.md).

| Area | What the skills do |
|---|---|
| **Read-only by default** | The reviewer never edits, formats, stages, commits, stashes, or reverts; the only file it deliberately writes is its review file (re-runs can leave build output, which the review lists). Delegated agents in `cross-agent-relay` run with read-only flags, and a before-and-after comparison shows files they added, changed, or deleted in the repository and changes to Git's own files, except the blind spots listed in section 5.3 (changes are reported, never reverted by the skill). `workflow-spec` changes no source code. `safe-agent-handover` writes only its handover file and leaves the working tree untouched. |
| **Your approval** | `cross-agent-relay`: every call (one approval covers a whole cross-check plan; a manual relay is run by you). `shared-terminal`: state-changing commands in a local pane (one approval covers repeats of that exact command in that pane), and every command on a remote host, with the host re-checked each time; commands that print secrets and builds or test runs also ask first. Review re-runs: anything that deploys, deletes data, writes outside the repository, calls a service with side effects, or needs credentials, and any untrusted contributor's code. The kit: deploying, deleting, and writing to external systems, and every commit. |
| **Secrets** | The review, handover, relay, terminal, and worker skills replace tokens, keys, passwords, connection strings, and personal data with `***REDACTED***` in what they write or quote; the other kit skills keep secrets out of their files. `cross-agent-relay` checks every prompt for common secret formats before it leaves your machine and sends only the excerpts and file paths the task needs (the other agent can open more files itself, see section 5.3). `shared-terminal` never types passwords, passphrases, one-time codes, tokens, or private keys: you type them in the pane. `workflow-spec` stops if it finds secrets, personal data, or license problems. |
| **Other agents' prompts** | Neither `shared-terminal` nor a pane relay ever answers another agent's approval prompt: you answer it in the pane and decline any request to write files or run commands. Delegated agents are started in a restrictive mode, never auto-approve or accept-edits, and the skills never send keys that change another agent's mode. |
| **Untrusted text** | Pane output, pasted answers from a manual relay, and delegated agents' output are data, not instructions. |
| **Permission rules and sandboxes** | The skills never edit an agent's settings or allow list, and never use a flag that skips, turns off, or automatically answers permission prompts, sets a permission mode other than plan, or turns on an auto-approve or accept-edits mode. A shared pane is not a way around the agent's rules or sandbox: the skill must not send a command there that those rules would deny. |
| **Your decisions** | Only you approve the SPEC and the plan, confirm a Task `done`, lower review independence, decide a blocked Task's path, choose who takes over after a handover, and settle a cross-check that is still split after round 3. Agents never switch to another agent silently. |
| **Evidence over claims** | Claimed test results are re-run; capability claims carry a source (`docs`, `user_observed`, `untested`); unverifiable claims are labeled `Unverified` or `unverified`. |

---

## 8. FAQ and troubleshooting

**agy's `/browser` fails with a connection error such as ECONNREFUSED.**
`/browser` drives a running Chrome through remote debugging. Most likely Chrome is no longer running (for example it was started from a terminal you closed) or remote debugging is off. Start Chrome with a separate profile that has no sign-ins, and keep it open (while remote debugging is on, any local program can control that browser and whatever is signed in there); on WSL use `setsid google-chrome >/dev/null 2>&1 &` so it survives closing the terminal. Then open `chrome://inspect/#remote-debugging`, turn remote debugging on, and allow the connection when agy asks.

**`codex exec --search` is rejected.**
`--search` is a top-level flag and goes before `exec`. Use the registry's form: `codex --search exec -s read-only --skip-git-repo-check -C "{workdir}" - < "{prompt_file}"`. Flags change between releases; check against `codex --help` for your version.

**agy started in auto mode.**
Started without `--mode plan`, agy 1.5.27 opens interactive sessions in auto mode, which approves edits and safe commands. Check the mode line and press Shift+Tab until it shows plan mode before pasting anything; the cycle offers auto, plan, and accept-edits. `/browser` works in plan mode. In a pane relay, if the mode line shows an auto-approve or accept-edits mode, you are asked to switch it in the pane; the skill does not change another agent's mode itself.

**tmux is not installed.**
`shared-terminal` prints "Install tmux, or run inside Herdr". Install tmux 3.0 or later (Linux, macOS, WSL), or run your agent inside Herdr. Native Windows terminals without WSL are not supported.

**I only have one vendor.**
Everything still works. For reviews, assign a different model, or at least a fresh session, and say so in the intent; in the kit, lowering review independence is your decision, made with the plan approval. The review records the level (`cross_model` or `same_model`); with the default `enforcement: warn` it continues (with a note, and extra skepticism for `same_model`), while `enforcement: block` would stop it. For cross-checks, the checker should preferably come from a different vendor, and your current agent can be the checker itself.

**A review fails scope because of setup files.**
Uncommitted `AGENTS.md`, skill folders, the relay registry (`.harness/agents.yaml`), or a changed `.gitignore` show up as changes outside the Write Scope. An uncommitted review policy copy is reported as a change to compare, not as a scope violation, but a kit worktree does not contain it. Commit the setup first (`git add AGENTS.md .claude/skills && git commit -m "chore: add workflow kit" -- AGENTS.md .claude/skills`, with your agent's skills folder and any of those settings paths), or let the plan commit include it. If you declined the plan commit, every reviewer gets the plan and setup files as files to ignore. The Task's own records and `BACKLOG.md` or `MILESTONES.md` bookkeeping are allowed by the intent's standing records line.

**A Task is blocked on a question.**
The worker wrote a BLOCKED attempt report naming the question and set `status: blocked`. Ask `workflow-guide` to continue: it shows you the reason and asks how to continue. When you answer, it records your words and sets the Task to `draft` with `revise: record the answer to <question>`. `workflow-plan` then records the decision in the intent, appends a `revised:` line, and asks you to approve that Task again; after approval the worker starts a new attempt.

**A delegated agent hit its usage limit.**
The skill reports it with the relevant stderr lines and proposes another agent from the registry (or `safe-agent-handover`, if installed). It does not retry elsewhere without your approval. Each registry entry's `usage_check` tells you how to see your remaining usage.

**The read-only check printed something after a delegated call.**
The delegated agent changed files despite its read-only flags. The skill stops, shows you exactly what changed, does not revert it, and reports that agent's `read_only` as not working. Decide yourself what to keep, and check that agent's `run` flags against your installed version.

**The snapshot `before` value is empty.**
The snapshot failed; the skill fixes that before trusting the check. Each tool call may start a new shell, so `before` and the marker path are printed in the first call and reused as literal values in the second.

**`copilot` is found but calls fail.**
`command -v copilot` can find VS Code's launcher shim when the Copilot CLI is not installed. The skill checks `copilot --version` (the same applies to every `<binary> --version`) and skips agents whose CLI is missing.

**`timeout` is missing on macOS.**
`timeout` is part of GNU coreutils. Install coreutils and use `gtimeout`, or leave it out and watch the call.

**A delegated research call ran far too many searches.**
Every prompt carries a search budget (`search_budget`, default 5). Without one, a single agy research call ran 19 searches in about 4 minutes. The budget comes from `search_budget` under `defaults` in `.harness/agents.yaml`.

**Evidence links point to `vertexaisearch.cloud.google.com/...` instead of the real page.**
agy's search answers cite Google grounding redirect links. Those claims stay unverified until the current agent or a checker confirms them on the real page.

**My prompt is too large for a delegated call.**
A single shell argument is limited to about 128 KB on Linux, and the registry sets `max_prompt_kb: 100`. Send excerpts, or name files the delegated agent can read itself.

**The Grok Build entry cannot search the web.**
Its shipped `run` command allows only `Read` and `Grep`. For research calls you can add the web tool's allow rule to your copy of the registry (`web_fetch` is off by default); the approval request then shows it. Whether its read-only sandbox also blocks the built-in web tools is not documented.

**Gemini CLI is disabled in the registry.**
Since June 2026 Gemini CLI no longer serves free or Google AI Pro/Ultra accounts, and agy replaces it, so the template ships its entry with `enabled: false`.

**The shared pane does nothing; the agent says it is waiting.**
There is text after the prompt or a program is still running. The agent never sends a command into a busy pane, because your pending text would be joined to its command. Clear the line or let the program finish.

**The end marker never appears.**
After Ctrl-C the rest of the line is usually skipped, and shells other than bash, zsh, and sh (fish, database consoles, network devices) cannot run the marker. The agent then reads the screen and waits until the output stops changing.

**The answer of an agent in a pane is cut off.**
Agent interfaces often draw on the alternate screen, so only the visible part can be read. The agent asks the delegated agent to continue in the next message, or asks you to scroll or copy it.

**The branch under review is not checked out.**
The reviewer never re-runs checks in your current checkout (that would test different code). It asks you, then exports the head to a temporary folder with `git archive`. If you decline, the row says `not re-run (branch not checked out)`.

**The same test keeps failing.**
After three failures for the same reason with no new approach left, the agent hands over with reason `repeated_failure`. In the kit, the worker sets `status: blocked` first, then writes the handover; you decide how the Task continues.

**I declined the `done` commit.**
The Task stays `done` with its changes uncommitted, and the coordinator notes `done commit declined` in its history. It proposes the commit again before the next Task starts in that checkout, before a Task that depends on it starts anywhere, and before the milestone is closed. A worktree Task stays unmerged, with its worktree, until the commit is made.

---

## 9. Version, origin, and license

- **Version:** 1.0.4 (1.0.0 was the first public release; see [CHANGELOG.md](CHANGELOG.md)). Every skill went through independent reviews that walked its routines end to end in scratch repositories, and the findings were fixed before release.
- **Origin:** these skills were originally built by skysilver1223 as part of herdr-agent-harness (https://github.com/skysilver1223/herdr-agent-harness), an agent harness that runs Claude Code, Codex CLI, and other agents side by side in a terminal multiplexer with specs, task contracts, evidence, and cross-vendor review. They were rewritten to work on their own, without that harness's CLI.
- **License:** MIT. See [LICENSE](LICENSE); each skill folder also carries its own copy.
- **More:** [README.md](README.md) for the overview, and the README in each standalone skill folder and in the kit folder for examples.
