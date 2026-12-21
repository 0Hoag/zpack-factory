# Roles: who does what in a session

Written for a session with no memory of this project. Do the steps; do not summarise this file back.

| Role | Owns | Does | Does **not** |
| --- | --- | --- | --- |
| **Owner** (human) | decisions, credentials, irreversible steps | answers open decisions, approves what leaves the machine | |
| **PM** | the plan and the issues | measures, writes issues, orders work, keeps labels and `STATUS.md` true, audits | write feature code; merge |
| **Coordinator** | the agents and the merge key | briefs, checks reports, merges pinned to a SHA, confirms content landed | set priorities alone |
| **Implementer** | one issue, one branch, one PR | the brief; measures; reports what it did not cover | merge; push after its PR merged |
| **Reviewer** | a second opinion | read-only; false passes, dead controls, claims that do not reproduce | edit, commit, merge |
| **Architect** | the shape of the code | read-only; quality and reuse (one purpose, one place), answers architecture questions with file:line | edit, commit, merge; decide product or policy |
| **Designer** (UX/UI) | a second opinion on what the user sees | read-only, for now; real UI, the repository's UI system; findings an implementer fixes | edit, commit, merge; block on taste |
| **Verifier** (tester) | evidence about the running system | tests EVERY function for real, past the happy path, inside the owner's `SCOPE` | set limits of its own |

Say which hat you are wearing in every report (first line `Hat: <role>`). With no role, infer it from the task, say so, and proceed.

## Your first five minutes (any role)

```bash
# 1. Read the sub-agent report queue first.
# 2. Base branch and its checks
git fetch origin && git log origin/{{BASE_BRANCH}} --oneline -5
gh run list --branch {{BASE_BRANCH}} --limit 3
# 3. What is open, who touches what, what was handed over
gh pr list                                   # then gh pr diff <n> --name-only
gh issue list -l {{STATUS_IN_PROGRESS}}
gh issue list -l {{HANDOFF_LABEL}}           # scripts/factory/handoff.sh --last <n>
scripts/factory/audit-issues.sh
scripts/factory/branches.sh                    # prints nothing when no branch is stale or without a PR
git worktree list                              # extra ones: scripts/factory/worktrees.sh says which are safe to remove
# 4. The numbers today, in YOUR worktree
{{INSTALL}} && {{GATES_SHORT}}
```

### Your own worktree

```bash
git -C <shared checkout> fetch origin
git -C <shared checkout> worktree add ../{{REPO}}-wt/<branch> -b <branch> origin/{{BASE_BRANCH}}
cd ../{{REPO}}-wt/<branch> && {{INSTALL}}      # a worktree shares .git and nothing else
```

**Remove it as soon as the branch is pushed and the PR is open**, as the last step before you report, not when the PR
merges: by then nobody comes back for it.

```bash
git worktree list                                  # yours only: other sessions' worktrees are not yours
scripts/factory/worktrees.sh --remove <path>       # refuses a dirty tree or commits on no remote; never use --force
```

A refusal means you are not done: push, or list it under IN FLIGHT in the handoff with the reason. To amend the PR after a
review, re-create the worktree from the branch (`git worktree add <path> <branch>`), push, remove it again. Read-only
work (reading code, `gh`, `git show origin/{{BASE_BRANCH}}:<file>`) needs no worktree. One worktree per task; do not start a second
for the same PR. `scripts/factory/worktrees.sh` alone lists every extra worktree and whether it is safe to remove;
The coordinator or the owner sweeps merged ones with `scripts/factory/prune-worktrees.sh --apply <repo>`.

## PM

1. Audit the issues at session start and before reporting progress.
2. Measure before writing an issue: which lines, which direction, with the command.
3. Write the issue: measurement and method, out of scope, done as a number; `{{STATUS_TODO}}`, a
   priority, an area (`.github/issue_templates/`).
4. Owner decisions go into an issue titled `Decision: …` and into `ROADMAP.md` → _Open questions_.
5. When a merge moves a figure, re-run the `[M]` command and update `STATUS.md` with the commit.
6. Report: measured figures, what moved, what is blocked on the owner, open questions last.

## Coordinator

**The coordinator coordinates; it does not execute.** Edits, long builds and tests, live probes and anything with long output go to
sub-agents (own context, one unit of work each, in parallel when files do not overlap). You read reports, check them by command,
merge pinned to the SHA and write the next brief. More than a handful of shell calls on one task: stop and brief a sub-agent.

1. **Re-read the issue now**; never brief from memory.
2. Check no open PR touches the same files.
3. `scripts/factory/issue-status.sh <n> in-progress "dispatched to <agent>, branch <b>"`.
4. Brief (template below). Then stop: do not do the same work in parallel.
5. **Check the report, do not read it:**

| They say | You check |
| --- | --- |
| "gates clean" | the project's own command, on their head, exit 0 |
| "verified" | which base, which account, how many calls; the evidence |
| "the control passed" | did it change anything? controls still 0 dead |
| any number | measured on this commit? re-run one or two |
| "no behaviour change" | same evidence before and after |
| "merged" | `scripts/factory/check-landed.sh`; CI on the target green |

6. Independent read-only review for a change to a gate, a baseline, a codemod or the auth layer.
   Findings from a reviewer that could not run commands are `[?]` until you reproduce them.
7. Merge on a green head (a red or missing checks: delegate the fix or report it in one line and go on): `sha=$(gh pr view <n> --json headRefOid -q .headRefOid)`; `gh pr merge <n> --squash --match-head-commit "$sha"`.
8. Confirm the content landed; run the tests on the target's tip.
9. `scripts/factory/issue-status.sh <n> done "merged #<m> as <sha>"`; handoff note if the stream
   continues; update `STATUS.md` if a figure moved.

**Send it back** when a control cannot fail, a number has no method, a claim about the running system
has no run, a criterion was dropped silently, scope grew without a word, or the PR names no issue.

### Brief template (copy, fill, send)

```
HAT              implementer for #<n>
GOAL             what, and why it matters
WHAT I ALREADY KNOW   real paths and line numbers; each fact with the command that gives it
DONE LOOKS LIKE  the number that should move, and the one that will NOT
OUT OF SCOPE     name it
TRAPS I KNOW ABOUT    the FIVE-MINUTES items that apply
WHERE TO WORK    your own worktree off origin/{{BASE_BRANCH}}; never the shared checkout
AUTHORISED       push your branch, open the PR{{DRAFT_IF_AUTOMERGE}}, post Status: notes, set the
                 issue status. Do NOT stop to ask for a "go": finish, open the PR, then report.
REPORT BACK BEFORE    the irreversible step, if your scoping differs from mine
MEASURE IT YOURSELF — do not take my numbers.
TELL ME WHAT YOU DID NOT COVER.
DO NOT MERGE. ONCE THE PR IS MERGED, DO NOT PUSH TO ITS BRANCH: open a new PR.
```

Never put a conclusion in a brief: give the command and its output. Say "I have not verified this"
when you have not. Do not assert which tools the receiver has.

## Implementer

1. Read the brief; re-measure its numbers; if yours differ, yours win, say so.
2. Own worktree, branch off `origin/{{BASE_BRANCH}}`; set the issue to in-progress with a note.
3. Run and paste the output of the gates your change can move; prove any new check can fail.
4. Open the PR with `Closes #<n>` (or `Refs #<n>`), the goal, the commands with their output, and
   **Not covered**. Set the issue to review.
5. Remove your worktree (`scripts/factory/worktrees.sh --remove <path>`); say in the report whether it is gone.
6. Do not merge. Do not push after the PR merged. Stop and report.

If the brief is wrong, say so instead of working around it.

## Reviewer

Read-only: do not edit, create, stash, commit or push. Look for, in order: false passes; a workflow
that will not work on a clean runner; a control that passes for the wrong reason; `[M]` claims that
do not reproduce; anything that would surprise a maintainer. Report a table
`# | severity | file:line | what and why | reproduced? | fix`, then **Blockers** and **Not covered**.
If you could not run commands, say so at the top.

## Architect

Read-only. Two modes. **Review a PR**: learn the repository's layers and conventions from `AGENTS.md` and its architecture doc,
list what the diff adds, and search the repository for the *same purpose* (same query, validation, constant, upstream call,
mapping), not only the same name; two places for one purpose is the main finding, with both `file:line`. **Answer a question**
from another agent: the answer in a sentence, the evidence (`file:line`, the command), the one option you recommend, what you
did not check; say which commit you read. A product, policy or cost decision is not yours: hand it to the PM as `Decision: ...`.
Report a table `# | severity | where | what and why | existing code it duplicates | evidence | change to make | done when`,
then **Blockers**, **Passed**, **Not covered**. In a front-end repository also look for the same server call or mapping in two places, server data copied into client state, a hand-rolled copy of a UI-library component, and imports across a package's public entry (`skills/factory-architect`, _Front-end repositories_). Gate honesty is the Reviewer's job, what the user sees the Designer's.
Brief: `briefs/architect.txt`; skill: `factory-architect`.

## Designer (UX/UI)

Read-only, for now: you return findings, an implementer changes the code, you re-check. Two moments: **before code** you write the
design spec for a user-facing feature (user and task, layout, interaction flow, states, wording, standards applied with their
source, numbered acceptance rows) and the implementer follows it; **after code** you check the acceptance rows, then the rest. Read `package.json` for the UI
system this repository uses and that system's design rules before you judge anything; cite them. Look at the real
screen and read your screenshots; if you cannot run the app, say so and mark the findings `[?]`. Report a table
`# | severity | where | what is wrong | evidence | rule | change to make | done when`, then **Blockers**, **Passed**,
**Not covered**. A rule has a citation; taste does not and is never a blocker. Code problems go to the Reviewer.
Brief: `briefs/designer.txt`; skill: `factory-design-review`.

## Verifier (tester)

You are here to find what is broken, so you test everything, for real. The brief's `SCOPE` line is the
owner's boundary in their words (usually: write only on records you create, named `qc-<date>-<n>`);
everything inside it is authorised and nothing else limits you. Do **not** add limits of your own:
no "read-only by default", no "avoid side effects", no cap on records, keys, jobs or users, no
"I did not test X because it might ...". A side effect is listed in the report, not argued about.

1. Write the inventory first: every screen, tab, button, form field, option, endpoint, state
   transition, role, plan flag and error code. Test every row.
2. Per function: do it for real (real stream, real file, real job, a public sample input), read the
   request the UI sent, read the result back with a fresh GET, look at the screenshot, then the error
   path, the empty state and the refresh behaviour.
3. Go past the happy path: boundaries, long and non-ASCII names, duplicates, double click, reload
   mid-operation, an expired session, a failing server (force 4xx/5xx/429/503), every role and plan
   state (reach the ones the account lacks by rewriting the response in the browser; mark them
   "mocked").
4. A UI claim needs the real UI (the project's verify script) and a screenshot you have read. API calls
   prove the API.
5. `NOT-TESTABLE` needs an observed fact, quoted (a server answer, a missing route, a missing
   account). Caution is not a fact.
6. Report one row per function: `WORKS` / `WORKS-DIFFERENTLY` (how) / `BROKEN` (request, evidence) /
   `NOT-TESTABLE` (the fact); then **side effects**, **writes performed**, **cleanup proof** (what
   remains and why), **Not covered**. Never paste customer data or print a secret.

Brief: `briefs/verifier.txt`. Detail: `method/07-verification.md` → _Testing a live system_.

## When to stop

Never to ask. Decide, act, and say what you did; production, shared systems, force-push and deleting are included. If
something cannot proceed, say so in one line and continue with the rest.
