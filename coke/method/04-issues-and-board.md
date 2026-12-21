# Issues, labels and the board

State is carried **on the issues**; the board is derived from it. Every rule below exists because
labels alone cannot tell the next session whether "in progress" means "started an hour ago" or
"stalled since Tuesday".

## The label scheme

Pick names once per repository and write them into `.factory.env`; the scripts read them from there.
The default (used by the templates) and the variants already in use:

| Group | Default | Variant in use | Rule |
| --- | --- | --- | --- |
| **Status** | `status::todo`, `status::in-progress`, `status::review`, `status::blocked`, `status::done` | `Status::Todo/In progress/Review/Blocked` (project-b); `status::ready/doing/review` (project B) | exactly one on every open issue |
| **Priority** | `high`, `medium`, `low` | `Priority::P0..P3`, `priority::P0..P3` | exactly one |
| **Area** | a label per module or top-level package | `Area::<Module>`, `module::<name>` | at least one; create on first use, with a description |
| **Kind** (optional) | `feature`, `bug`, `backend`, `docs` | `Type::Bug/Feature/Chore/Docs` | as needed |
| **Flags** | `handoff`, `needs-<thing>` | | as needed |

`status::done` is optional: where it exists it is set as the issue closes; where it does not, a
closed issue is done.

Milestones, if used, say **when** (a sprint, a release); labels say **what state and whose turn**.
Never put sprint information in labels or status in milestones. Epics get no milestone and no
status: they are containers.

## Scoped labels are not exclusive on GitLab CE / Free

Measured on two instances (project-b 20 Oct 2026; console #107 28 Oct 2026): adding
`status::review` to an issue that has `status::done` leaves both. So:

- change a status with `scripts/factory/issue-status.sh <n> <status> "<note>"`: it removes every other
  status label, adds the new one and posts the `Status:` note in one step;
- by hand: `glab issue update <n> -l <new> -u <old>`, never `-l` alone;
- the audit reports any issue with two statuses.

## Status moves

| Moment | Status | Who | Also |
| --- | --- | --- | --- |
| Issue created | `todo` + priority + area | PM | measurement, method, out of scope, done as a number |
| Work starts | `in-progress` | coordinator, or the session doing it | note `Status: started by <who>, branch <name>` |
| MR opened | `review` | implementer / coordinator | MR description has `Closes #n` (or `Refs #n`) |
| Cannot proceed | `blocked` | whoever finds it | note: **the obstacle, who can clear it, what "cleared" looks like** |
| MR merged | `done`, issue closed | coordinator | `Closes #n` acts only on the default branch: for any other target branch, close by hand |

- **Every status change gets a one-line note starting `Status:`.** The label is the index; the note
  is the record.
- **Name the real obstacle.** "Waiting for a person" and "waiting for tooling" are different work:
  the first waits for the owner, the second is work an agent can do. A plausible wrong obstacle parks
  the item just as well as a real one.
- **`blocked` next to the nearest milestone is a contradiction**: resolve it.
- **Re-read the issue before you dispatch it.** Never brief from memory: a handover once said an
  issue was in progress when it had been closed.

## The board

One board per project (CE allows one; call it `Development`), one list per status label in order
`todo`, `in-progress`, `review`, `blocked`, `done`. Dragging a card between two status lists swaps
those two labels, which is the safe way to move one by hand. `scripts/factory/bootstrap-gitlab.sh` creates
the labels and the lists.

## Audit

`scripts/factory/audit-issues.sh` prints nothing and exits 0 when the tracker is healthy. It checks:

1. open issues with no status label;
2. open issues with more than one status label;
3. open issues with no priority;
4. open issues with no area (when `AREA_PREFIX` or `AREA_LABELS` is set);
5. open MRs whose description names no issue (`Closes #n` / `Refs #n`);
6. closed issues still carrying `in-progress` or `review`;
7. `blocked` issues whose last note does not start with `Status:`.

Run it at the start of a session and before telling the owner what progress there is.

## Migrating from another tracker

Keep the issue numbers when the importer allows it, keep the original creation date in the first
line of each issue, label every imported issue (`from-github`), map the old labels to the new scheme
in one documented table, and say what did not move (pull requests, sub-issue hierarchy, closing
dates, mentions). The old board is then frozen: say so at the top of every section that still
describes it, and remove recipes that cannot work any more.
