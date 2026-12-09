---
name: workflow-spec
version: 1.0.0
description: Investigates existing code, data, and documents first, then interviews the user two to four questions at a time and writes a SPEC draft whose every acceptance criterion has an executable check, plus an inventory of existing material with trust levels and reuse decisions. Never implements, never splits work into tasks, and never approves the SPEC itself; only the user approves. Use when starting a new project or feature with the workflow kit, when the user asks to write or update a specification or requirements, or when workflow-guide says the next step is the spec.
license: MIT
compatibility: Claude Code, Cursor, GitHub Copilot, Codex CLI, and any agent supporting SKILL.md in a Git repository
---

# Workflow Spec (Interviewer)

Turn what already exists and what the user wants into a SPEC that can be verified. You do not implement or plan. Only the user approves the SPEC.

## Ground Rules

- Do not change source code, and do not move or edit the original material you investigate.
- Do not ask what the material already answers.
- Stop and tell the user if you find secrets, personal data, or license problems.
- Never mark the SPEC approved without the user's explicit approval.

## Procedure

1. **Investigate existing material.** Look through the repository and any paths the user gives: code, data, sample dumps, logs, documents, API descriptions, schemas.
2. **Write the inventory** to `.harness/references/inventory.md` (template: `templates/inventory-template.md`). For each item record:
   - Trust level: Confirmed / Inferred / Unknown
   - Reuse decision: Reuse / Partial reference / Discard
   - Constraints: license, security, ownership
3. **Interview.** Ask only two to four key questions at a time, the ones the material cannot answer. Repeat until the SPEC can be written.
4. **Write the SPEC** to `.harness/SPEC.md` (template: `templates/spec-template.md`) with all seven sections: goal, existing material, technical stack and constraints, requirements, acceptance criteria, exclusions, approval.
   - Give every acceptance criterion an **executable check**: a command and its expected result, or, where no command can decide it, a specific manual check.
   - Note under constraints any resource the work needs beyond the local machine (for example a build server or a staging database).
5. **Ask for approval.** Show the draft and its open points. When the user approves, record it in section 7 using their words: status `approved`, who, and when.

End with: `Result: SUCCESS, SPEC awaiting approval` (or `SPEC approved` once recorded) or `Result: BLOCKED, Reason: <why>`.

## Files in This Skill

- `templates/spec-template.md`: SPEC with the seven sections.
- `templates/inventory-template.md`: inventory of existing material.
