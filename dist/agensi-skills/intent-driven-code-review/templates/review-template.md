Verdict: {{VERDICT}}
<!-- The first line must be exactly "Verdict: APPROVED" or "Verdict: CHANGES_REQUESTED".
     No other line in this file may start with "Verdict:".
     Save in the review folder (default .harness/reviews/) as {{TASK_ID}}-review-{{N}}.md.
     Never overwrite an earlier review. -->

# Review: {{TASK_ID}}-review-{{N}}

## Summary

- Task: {{TASK_ID}}
- Intent: {{INTENT_PATH_OR_NONE}}
- Change: `{{BASE_COMMIT}}..{{HEAD_COMMIT}}` on `{{BRANCH}}` (uncommitted changes included: yes / no)
- Reviewed: {{DATE}}
- Reviewer: {{REVIEWER_AGENT}}
- Author: {{AUTHOR_AGENT}} (source: {{HOW_THE_AUTHOR_WAS_DETERMINED}})
- Review level: {{REVIEW_LEVEL}}
  <!-- cross_provider | cross_model | same_model | human | unknown -->
- Policy: {{POLICY_PATH}} (project copy or skill default)
- Unverified criteria: {{IDS_OR_NONE}}

## Scope Check

- Files changed: {{COUNT}} (all inside Write Scope: yes / no)
- Outside Write Scope: {{FILES_OR_NONE}}
- Excluded as review records or re-run output: {{FILES_OR_NONE}}
- Not items violated: {{ITEMS_OR_NONE}}
- Invariants: {{EACH_INVARIANT_AND_HOW_IT_WAS_CONFIRMED}}

## Evidence Cross-Check

| Criterion | Author claim | Re-run result | Diff supports it | Judgment |
|---|---|---|---|---|
| AC-001 | {{CLAIM}} | {{RERUN_RESULT}} | yes / no | OK / Mismatch / Not met / Unverified |

<!-- List every acceptance criterion. Write "no claim" or "not re-run (reason)" instead of leaving a cell empty.
     Combine judgments when several apply, for example "Mismatch; Not met". -->

Files created or changed by re-runs: {{FILES_OR_NONE}}

## Review Axes

| Axis | Result | Evidence |
|---|---|---|
| requirement_coverage | PASS / FAIL / NA | |
| correctness | PASS / FAIL / NA | |
| regression_risk | PASS / FAIL / NA | |
| security_and_secrets | PASS / FAIL / NA | |
| maintainability | PASS / FAIL / NA | |
| verification_quality | PASS / FAIL / NA | |
| intent_alignment | PASS / FAIL / NA | |
| project focus: {{ITEM}} | PASS / FAIL / NA | |

<!-- Any FAIL means CHANGES_REQUESTED. Put nitpicks under Non-blocking Suggestions, not FAIL.
     One defect fails every axis it independently breaks; name the defect in each FAIL row.
     Delete the project focus row if there are no project-specific points. -->

## Immediate Rejection Check

- [ ] intent_not_violation: the change violates an item listed under Not
- [ ] security_and_secrets_finding: a secret is exposed or a serious security flaw is introduced
- [ ] evidence_mismatch: a claimed result differs from the diff or a re-run
- [ ] unmet_acceptance_criterion: an acceptance criterion is not satisfied

<!-- Check every box that applies. One checked box means CHANGES_REQUESTED. -->

## Earlier Change Requests

<!-- Follow-up rounds only: each earlier change request as fixed, partly fixed, or not fixed, with evidence.
     Write "none (first review)" otherwise. -->

- {{CR_NUMBER}}: {{FIXED_PARTLY_NOT}}, {{EVIDENCE}}

## Change Requests

<!-- Required for CHANGES_REQUESTED: numbered and concrete. Say what to change, where,
     and how to confirm the fix. Write "none" for APPROVED. -->

1. {{CHANGE_REQUEST}}

## Remaining Risks and Non-blocking Suggestions

- {{RISK_OR_SUGGESTION}}
