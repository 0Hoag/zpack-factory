---
name: Factory resume
description: FIRST ACTION of every session in a GitHub repository run with the factory method, and again right after a context compaction - load it before you edit, branch or brief anything. Rebuilds the real state from GitHub and the repo (base branch, checks, open PRs, in-progress and handoff issues, tracker audit) instead of trusting memory or chat.
---

# Resume: find out what is really going on

Status you remember is status you have not checked. Run these before anything else and report what
they show. Do not re-derive what a handoff note already says; do not trust it either: confirm it.

## 0. Where am I

- If a `project-manager` agent exists, invoke it first to read the `handoff` issues board and check current work/blockers before taking on the next task (fall back to the direct `gh` commands in §2 if `project-manager` is unavailable).
- Which hat: PM, coordinator, implementer, reviewer? With no role given, infer it from your work, say which, and proceed; do not wait to be assigned.
- Read the sub-agent report queue / notifications first. An empty agent list does not mean nobody works.
- `pwd`, `git remote -v`, `git worktree list`. If you are in a shared checkout, plan to work in a worktree and to remove it once the PR is open.
  `<scripts>/worktrees.sh` lists the extra ones and says which are safe to remove; they are not yours to remove.
  `<scripts>/branches.sh` prints nothing when no branch is stale or holds commits with no PR; report what it lists.

## 1. Settings

Read `.factory.env` in the repository root (project, base branch, label names). If it is missing, read
`AGENTS.md` for the base branch and the label scheme; if both are missing, the repository is not onboarded:
say so and suggest the `factory-onboard` skill.

Scripts: the repository's `scripts/factory/` if it exists, otherwise `<this skill's dir>/../../scripts/`.

## 2. The commands

```bash
git fetch origin && git log --oneline origin/$BASE_BRANCH -5
gh run list --branch $BASE_BRANCH --limit 3                      # the run on the BRANCH, not on a PR
gh pr list                                              # open PRs, draft or not
gh issue list --state open --limit 100                      # all opened issues, group by status label (in-progress, review, blocked, todo)
gh issue list --label handoff                                # then, for each:
<scripts>/handoff.sh --last <n>                           # the last handoff note = current state of a stream
<scripts>/audit-issues.sh --summary                       # prints only findings and the counts
```

Then read `FIVE-MINUTES.md` (again, even if you read it before the compaction) and, before quoting any
figure, the status file's `[M]` command for it.

## 3. Report (short)

- base branch tip and check result;
- open PRs ((number, draft, checks) and what each touches;
- in-progress and blocked issues, with the last `Status:` note's date;
- per handoff issue: NEXT and BLOCKED ON from its last note, and whether they still hold;
- audit findings;
- what you will do next, or the question for the owner.

Two leaks to close immediately: a branch with commits and no PR (push it, open a draft PR) and a "done"
with no merged PR (it is not done).
