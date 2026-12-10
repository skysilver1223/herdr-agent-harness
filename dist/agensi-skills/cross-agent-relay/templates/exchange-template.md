# Exchange: {{TASK}}-{{AGENT}}-{{N}}

<!-- Save in the exchange folder (default .harness/exchanges/) as {{TASK}}-{{AGENT}}-{{N}}.md.
     Never overwrite an earlier record. Replace secrets with ***REDACTED***. -->

- Task: {{TASK}}
- Date: {{DATE_TIME}}
- Requested by: {{CURRENT_AGENT}}
- Delegated to: {{AGENT}} ({{VENDOR}}, model: {{MODEL_OR_DEFAULT}})
- Why this agent: {{REASON}} (capability: {{TAG}}, source: {{docs | user_observed | untested}})
- Approval: {{EXPLICIT_YES | COVERED_BY_CROSSCHECK_PLAN | MANUAL_RELAY | PANE_RELAY}} at {{TIME}}
- Secret scan: {{CLEAN | N_ITEMS_REDACTED}}

## Prompt

`{{PROMPT_FILE_PATH}}`

{{ONE_LINE_SUMMARY_OF_THE_PROMPT}}

## Command

```bash
{{RUN_COMMAND_AS_EXECUTED}}
```

<!-- For a manual or pane relay write: "Manual relay: run by the user in an interactive {{AGENT}} session ({{MODE_AND_TOOLS_THE_USER_REPORTED}})" -->

## Result

- Exit code: {{EXIT_CODE | n/a for a manual or pane relay}}
- Duration: {{SECONDS}} s
- Read-only check (content snapshot, modified-file scan, and Git-folder scan show no change): {{YES | NO_WITH_DETAILS}}

## Output

```text
{{AGENT_OUTPUT}}
```

## Notes

- Cross-check needed: {{YES | NO}} ({{WHY}})
- Follow-up: {{NONE_OR_NEXT_STEP}}
