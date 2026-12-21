---
name: Factory issue
description: Create a GitHub issue or change an issue's status (todo, in progress, review, blocked, done) the factory way - one status label, a priority, an area, and a "Status:" note on every change. Use instead of adding a status label by hand.
---

# Issues: one status, and a note every time

Labels are the index; the `Status:` note is the record. Status labels are **not exclusive** on GitHub: adding one alone leaves the issue in two board columns.

Scripts: the repository's `scripts/factory/` if it exists, otherwise `<this skill's dir>/../../scripts/`.
Label names come from `.factory.env` (`STATUS_LABELS`, `PRIORITY_LABELS`, `AREA_*`), never from memory.

## Create

Measure first: which lines, which direction, with the command. Then:

```bash
gh issue create --title "<title>" --label "<todo status>,<priority>,<area>" --body-file body.md
```

Body (or the `.github/ISSUE_TEMPLATE/` the repo has): **Goal**; **Measured** (each fact `[M]` with
command and commit, `[?]` if not reproduced); **Done looks like** (a number or evidence, and what will
NOT move); **Out of scope**. A product or policy question for the owner is an issue titled
`Decision: ...` with options and a recommendation; you do not decide it.

## Change status

```bash
<scripts>/issue-status.sh <n> <key> "<note>" --dry-run   # look first
<scripts>/issue-status.sh <n> <key> "<note>"             # removes other statuses, adds, posts "Status: <note>"
```

| Moment | Key | Note says |
| --- | --- | --- |
| work starts | `in-progress` | who, which branch |
| PR opened | `review` | `PR #<pr>`; the PR description has `Closes #<n>` (or `Refs #<n>`) |
| cannot proceed | `blocked` | **the obstacle, who can clear it, what "cleared" looks like** |
| PR merged | `done` (closes) | `merged #<pr> as <sha>` |

- `Closes #n` closes only for a PR into the default branch. Into any other branch: close with `done` by hand.
- Name the real obstacle: "waiting for a person" and "waiting for tooling" are different work.
- Re-read an issue before you dispatch work on it; never brief from memory.

Without the scripts: `gh issue edit <n> --add-label <new> --remove-label <old>` (never add alone), then
`gh issue comment <n> --body "Status: ..."`.
