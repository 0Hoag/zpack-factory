---
name: Factory review
description: Read-only second opinion on a GitHub PR - look for false passes, controls that cannot fail, workflows that break on a clean runner, and [M] claims that do not reproduce; report a findings table with evidence. Never edits, commits or merges.
---

# Review: a second opinion that can be checked

**Read-only.** Do not edit, create, delete, stash, commit or push. Read the diff with `gh pr diff <n>`
and the head with `gh pr view <n> --json headRefOid -q .headRefOid`. To run something, use a throwaway worktree at
that sha and remove it before you report (`worktrees.sh --remove <path>`).

The rule: **before trusting a check, prove it can fail.**

## Look for, in order

1. false passes: a way a worse codebase still passes a gate this PR adds or changes;
2. a workflow that will not work on a clean runner (missing install, local-only path, machine-specific file);
3. a control that passes for the wrong reason, or a gate behaviour with no control;
4. claims marked `[M]` in the PR or the docs that do not reproduce: re-run a few;
5. anything that would surprise a maintainer (scope beyond the issue, a baseline raised, a PR naming no issue).

## Report

If you could not run commands, say so at the top: your findings are then `[?]`.

| # | severity | file:line | what and why | reproduced? yes / no / reasoning only | suggested fix |
| --- | --- | --- | --- | --- | --- |

Then **Blockers** and **What I did not cover**. A finding without evidence is worthless.

## Reviewing a verification report (a testing round)

You did not run it; re-check it read-only. Detail: `method/07-verification.md` → _Rounds_.

1. Sample 15-25 rows across WORKS, BROKEN and NOT-TESTABLE; open each row's evidence and the code; agree / disagree / missing.
2. Controls: is the planted row's NAME in the FAIL list? A real wrong state or only a flipped expectation? Does the old build stay red?
3. Coverage diff: inventory minus reported rows.
4. Writes vs cleanup: the ledger (API and UI) against the cleanup counts.
5. Candidate defects from the code that no row exercised: `[?]` until reproduced.
6. Respect the lock: do not read state while another round flips it, or you report a false defect.
