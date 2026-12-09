# Attempt {{N}}: {{TASK_ID}}

Result: SUCCESS
<!-- If blocked: "Result: BLOCKED, Reason: ..." and explain below. -->

- Worker: {{TOOL_VENDOR_MODEL}}
- Date: {{DATE_TIME}}
- Base commit: {{GIT_SHORT_HASH}}
- Previous review addressed: {{REVIEW_PATH | none}}

## Summary of Changes

{{WHAT_CHANGED_AND_WHY_IN_A_FEW_LINES}}

## Files Changed

- `{{PATH}}`: {{REASON}}

## Evidence

| Criterion | Command or check | Exit code | Result | Key output |
|---|---|---|---|---|
| AC-001 | `{{COMMAND}}` | {{RC}} | PASS | {{ONE_OR_TWO_LINES}} |
| AC-002 | manual: {{WHAT_YOU_CHECKED}} | n/a | PASS | {{WHAT_YOU_OBSERVED}} |

Regression tests run: `{{COMMAND}}` → {{RESULT}}

## Previous Review Findings

| Change request | How it was addressed |
|---|---|
| {{CR_FROM_REVIEW | none}} | {{CHANGE}} |

## Remaining Risks and Questions for the Reviewer

- {{RISK_OR_QUESTION | none}}
