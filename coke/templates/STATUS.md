# Status snapshot

**Last re-run on `{{BASE_BRANCH}}` `{{SHORT_SHA}}`, {{DATE}}.** If that is not the tip, re-run each
`[M]` command before you quote it. This file goes stale faster than anything else: a stale line here
is quoted as authority. Fix it here first, then the issue, then tell whoever holds the old value.

| Mark | Meaning |
| --- | --- |
| **[M]** | measured: the command and the commit are given; re-run it |
| **[?]** | unverified: a reading or a report not yet reproduced |
| **[X]** | retracted: wrong, kept so the old value is not re-quoted |

## Gates

| Gate | Result | Command | Commit |
| --- | --- | --- | --- |
| {{GATE}} | **[M]** {{RESULT}} | `{{COMMAND}}` | `{{SHA}}` |

## Figures

- {{FIGURE}} **[M]** `{{COMMAND}}` on `{{SHA}}`

## Known red

- {{WHAT_IS_RED, since which commit, issue #n}}

## Corrections (do not re-quote)

- **[X]** {{OLD_CLAIM}}: really {{NEW}} ({{HOW_FOUND}}).
