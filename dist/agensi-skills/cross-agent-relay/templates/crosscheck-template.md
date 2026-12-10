# Cross-check: {{TASK}}-crosscheck-{{N}}

<!-- Save in the exchange folder (default .harness/exchanges/) as {{TASK}}-crosscheck-{{N}}.md.
     Never overwrite an earlier record. Replace secrets with ***REDACTED***. -->

- Question: {{QUESTION}}
- Answerer (A): {{AGENT_A}} ({{VENDOR_A}})
- Checker (B): {{AGENT_B}} ({{VENDOR_B}})
- Moderator: {{CURRENT_AGENT}} (also a participant: {{NO | AS_A | AS_B}})
- Plan approved: {{TIME}}; content covered: {{CONTENT_SUMMARY}}; max calls: {{MAX_CALLS}}
- Calls used: {{USED}} of {{MAX_CALLS}}
- Exchange records: {{LIST_OF_EXCHANGE_FILES}}

## Claims

| # | Claim | A | B | Evidence | Status |
|---|---|---|---|---|---|
| 1 | {{CLAIM}} | asserts / unknown | agree / disagree / cannot verify | {{URL_OR_FILE_LINE}} | agreed / disputed / resolved / unverified / split |

<!-- Status: agreed (B agreed in round 1), resolved (settled after a dispute, or by the checker's evidence for a claim A marked unknown; say how),
     disputed (still open), unverified (B could not verify; no further round), split (still disputed after round 3). -->

## Rounds

### Round 1

- B's check: {{SUMMARY_WITH_CLAIM_NUMBERS}}

### Round 2

- A's reply: {{CONCEDED_OR_REBUTTED_WITH_EVIDENCE}} {{OR "not needed"}}
- B's check: {{SUMMARY_WITH_CLAIM_NUMBERS}}

### Round 3

- {{OR "not needed"}}

## Outcome

- Result: {{CONSENSUS | SPLIT_USER_DECISION_NEEDED}}
- Agreed answer: {{ANSWER_OR_NONE}}
- Open positions (if split): A: {{POSITION_AND_EVIDENCE}} / B: {{POSITION_AND_EVIDENCE}}
- Claims that changed during the rounds: {{LIST_OR_NONE}}
