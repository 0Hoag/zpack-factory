# Five minutes before you start

Read this **before your first action**, and again **right after a context compaction**. Every item
is a mistake made on this project (or carried from another one, and marked so). Each has a `Cost:`
and a `Check:`. Add an item only with the incident that taught it.

Longer docs: `AGENTS.md` · `ROLES.md` · `ROADMAP.md` · `STATUS.md`.

---

## 1. Read the report queue before you act (carried from project-b)

> Cost: two agents' verification work was duplicated because the queue was not read first.

**Check:** sub-agent reports and notifications are your first read. An empty agent list does not
mean nobody is working.

## 2. Prove the check can fail (carried from project-b)

> Cost: six controls in one day exercised nothing; a seventh passed because a crash exited non-zero.

**Check:** plant the error in a throwaway worktree; require a non-zero exit **and** a pattern only a
real detection prints. Never undo a plant with `git checkout -- <path>`.

## 3. Never state a number you did not measure on this commit (carried from project-b)

> Cost: a figure was quoted all day after a merge changed it; a "correction" was also wrong.

**Check:** re-run the command or write `[?]`. Mark `[M]` / `[?]` / `[X]`; never swap a number silently.

## 4. Do not work in the shared checkout (carried from the project A console)

> Cost: a session found `HEAD` at a commit it had never pulled; another lost its worktree.

**Check:** your own worktree off `origin/{{BASE_BRANCH}}`; push early; open a draft MR.

## 5. Status labels are not exclusive here (carried from the project A console)

> Cost: adding a new status left the old one; the issue showed in two board columns.

**Check:** `scripts/factory/issue-status.sh`, or `glab issue update <n> -l <new> -u <old>`.

## 6. After a squash merge, check the content, not the commits (carried from both)

> Cost: commits pushed after an MR merged never reached the target; a test rewritten against a
> function another MR removed left the base branch red for days.

**Check:** `scripts/factory/check-landed.sh {{BASE_BRANCH}} <branch>`; run the tests on the tip.

## 7. Remove your worktree when the MR is open, not when it merges (carried from the code machine)

> Cost (2026-10-29): 6 worktrees (105 MB) were left on one host after one day, 4 of them already merged. The old rule
> said "remove it when the MR merges"; the session ended at "MR open" and nobody came back. Reported by the owner.

**Check:** the last step before your report: `scripts/factory/worktrees.sh --remove <path>`. A refusal (dirty tree, commits
on no remote) means you are not done. `git worktree list` before you end; it should show only the shared checkout.

## 8. A merged branch is rubbish: delete it (carried from the code machine)

> Cost (2026-10-29): 7 of the 12 remote branches of one repository were merged MRs from the day before, 42 to 118 commits behind
> the base. Nothing had flagged them. Found while tidying at the owner's request, deleted by hand.

**Check:** `scripts/factory/branches.sh` at the start and before you report; it prints nothing when the repository is clean.
Merge with `--remove-source-branch`. Delete a branch only because it finished a merged MR, never because it is on the base, and
never a protected or long-lived one.

## {{N}}. {{THIS_REPOSITORY'S_OWN_INCIDENTS: from git log, plans, findings; one per item}}

> Cost ({{DATE}}): {{what happened, what it cost, who caught it}}.

**Check:** {{the command or habit that prevents it}}.

---

## The one underneath all of them

**Proving an adjacent thing is not proving the thing.** A green typecheck proves imports resolve,
not that the feature works. When you are about to write "so this means…", check that you measured
*that*.

## After a compaction

1. Which hat are you wearing? Read the sub-agent report queue first.
2. `git fetch origin && git log origin/{{BASE_BRANCH}} --oneline -5`; `glab ci status --branch {{BASE_BRANCH}}`.
3. The last note of each handoff issue: `glab issue list -l {{HANDOFF_LABEL}}`, then `scripts/factory/handoff.sh --last <n>`.
4. Open MRs and in-progress issues; `scripts/factory/audit-issues.sh`.
5. `STATUS.md` with its marks; re-run before quoting. Do not re-derive what is already reported.
