# Roadmap and resume protocol

The order of work, the decisions behind it, and how to pick it up after a compaction or a change of
person. **State lives in GitHub, not here:** run _Resume_ first; this file says what the state means.

## Resume (do this first, after any compaction)

```bash
git fetch origin && git log --oneline origin/{{BASE_BRANCH}} -10
gh run list --branch {{BASE_BRANCH}} --limit 3
gh pr list                                      # open, and whether Draft
gh issue list -l {{HANDOFF_LABEL}}              # then scripts/factory/handoff.sh --last <n>
gh issue list -l {{STATUS_IN_PROGRESS}}
scripts/factory/audit-issues.sh --summary
```

A branch with commits and no PR is lost work: open the PR. A "done" with no merged PR is not done.

## Owner decisions (dated, do not re-ask)

Keep rows in date order.

| Date | Decision |
| --- | --- |
| {{DATE}} | Tracking is GitHub issues with one status label each and the board {{BOARD_NAME}}; handoff between sessions is a note on a `{{HANDOFF_LABEL}}` issue. |
| {{DATE}} | Agent docs and the project README are written in English. |
| {{DATE}} | The coordinator of a piece of work merges its PRs into `{{BASE_BRANCH}}` after verifying them (checks green on the exact SHA, merge pinned, content as described, landed afterwards), without asking per PR. It stops and asks for a red or missing checks, a conflict in a file the owner wrote, money, contracts, secrets, a real database, cluster or registry, force-push, or deleting data. (@factory `method/01` §13) |
| {{DATE}} | {{DECISION}} |

## The queue (in order; status lives on each issue)

| # | Work | Issue | Why this order | Done when |
| --- | --- | --- | --- | --- |
| 1 | {{WORK}} | #{{N}} | {{WHY}} | {{NUMBER_OR_EVIDENCE}} |

## Open questions (owner)

- {{QUESTION}} (issue #{{N}})
