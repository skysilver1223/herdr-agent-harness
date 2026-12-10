# Handover: {{TASK_ID}}-handover-{{N}}

<!-- Save in the handover folder (default .harness/handovers/) as {{TASK_ID}}-handover-{{N}}.md.
     Never overwrite an earlier handover.
     Fill every section; write "none" instead of leaving one empty.
     Replace secrets in commands and logs with ***REDACTED***. -->

- Task: {{TASK_ID}}
- Handed over: {{DATE_TIME}}
- From: {{SOURCE_AGENT}}
- To: {{TARGET_AGENT}}
  <!-- Write "undecided (user to choose)" if nobody has been picked yet. -->
- Reason: {{REASON}}
  <!-- quota_exhausted | context_limit | repeated_failure | blocker | agent_error | user_directed -->
- Intent: {{INTENT_PATH_OR_NONE}}

## 1. Completed Work

- Done and verified: {{DONE}}
- Files created or changed: {{FILES}}

## 2. Unfinished Work and Git State

- Not finished yet: {{UNFINISHED}}
- Branch and HEAD: `{{BRANCH}}` at `{{HEAD_COMMIT}}`

`git status --short -uall`

```text
{{GIT_STATUS_SHORT}}
```

`git diff --stat` (unstaged changes)

```text
{{GIT_DIFF_STAT}}
```

`git diff --cached --stat` (staged changes)

```text
{{GIT_DIFF_CACHED_STAT}}
```

## 3. Last Verification and Error Log

- Last command: `{{LAST_COMMAND}}`
- Exit code: {{EXIT_CODE}}
- What failed and why (best current understanding): {{FAILURE_ANALYSIS}}

```text
{{ERROR_LOG_EXCERPT}}
```

<!-- Keep the excerpt short: only the lines that explain the failure. Write "not run" if no check was run. -->

## 4. Blockers and Open Questions

- Needs a decision or outside input: {{DECISIONS_NEEDED}}
- Constraints discovered: {{CONSTRAINTS}}
- Approaches already tried (do not repeat): {{TRIED}}

## 5. Next Single Action

> **Next step:** {{NEXT_SINGLE_ACTION}}
>
> **Done when:** {{HOW_TO_CONFIRM}}

<!-- Exactly one concrete step: a command to run or a specific edit at file:line. -->

## Resume Checklist (for the next worker)

- [ ] `git rev-parse HEAD` prints `{{HEAD_COMMIT}}` (or a newer commit your workflow expects)
- [ ] `git status --short -uall` matches section 2 (ignore files in the handover folder and changes your workflow expects)
- [ ] Read the intent document, if one is listed
- [ ] Do the Next Single Action before anything else (unless your workflow says this handover is superseded)
