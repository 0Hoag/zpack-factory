---
name: Factory verify
description: Before trusting a check, a gate, a number, an error diagnosis or "it merged" - prove the check can fail, measure on the current commit with [M]/[?]/[X] marks, classify errors from body and headers, and confirm content landed after a squash merge.
---

# Verify: proving an adjacent thing is not proving the thing

Detail and incidents: <https://github.com/Kenroly05/zpack-factory/blob/main/coke/method/07-verification.md> (GitLab wording; see github/docs/gitlab-vs-github.md) and `method/10-pitfalls.md`.

## A check is trusted only after it failed on purpose

Plant an error of the kind it claims to catch, in the place it claims to look, in a **throwaway worktree**.
Require both a non-zero exit **and** an output only a real detection prints (the planted identifier, the
rule name). A crash, a typo in the command and a missing dependency also exit non-zero. Never undo a plant
with `git checkout -- <path>`: it deletes uncommitted work.

A `0` from a new command needs a positive control: run it on a case you know matches. Use POSIX classes
(`[[:space:]]`), not `\s`/`\b` (macOS `grep -E`). Use the project's own scripts, not a bare `tsc`/`npx`.

## Numbers

- `[M]` measured: the command and the commit next to it. `[?]` not reproduced. `[X]` retracted, kept.
- Shared checkouts under `<workspace>` may be stale or dirty: `git fetch` and measure on `origin/<branch>` (`git grep` / `git show` / a worktree), never on the local checkout, and state the SHA.
- Never state a number you did not measure on this commit. Yours wins over a document: fix the document.
- A count in a report from another agent is `[?]` until you re-run it.

## Errors

Read the body and the headers before naming a cause; change one variable at a time. 401 is a missing
token, not 403; a body naming an allowlist is a gateway; a `server:` header names who answered. A 404/405
from a shared backend on a route the reference client has is a backend gap, not a client bug.

## "Merged" and "nothing changed"

- After a squash merge compare content, not commits: `<scripts>/check-landed.sh <target> <branch>`
  (scripts: the repo's `scripts/factory/`, else `<this skill's dir>/../../scripts/`). `+` lines did not land.
- Then run the tests on the target's tip: another merge may have broken what you merged.
- For work declared mechanical, record the same evidence on the base and on the result; a difference is a bug.

## Testing a live system: everything, for real

Detail: `method/07-verification.md` → _Testing a live system_. When you are the tester:

- **The owner sets the limits, you set none.** The brief's `SCOPE` line is the owner's boundary (usually:
  write only on your own `qc-` records). Inside it everything is authorised and done for real: create,
  edit, delete, start, stop, send, test, upload, publish real input, run real jobs, add and remove
  users, change a setting (read it first, restore it), issue and revoke credentials. Never add
  "read-only by default", "avoid side effects" or "at most one"; list side effects in the report.
- **Inventory first**: every screen, tab, button, field, option, endpoint, state, role, plan flag and
  error code; test every row, past the happy path (boundaries, long and non-ASCII names, duplicates,
  double click, reload mid-operation, expired session, forced 4xx/5xx/429/503, every role and plan state:
  reach the ones the account lacks by rewriting the response in the browser and mark them "mocked").
- **A UI claim needs the real UI** and a screenshot you read; API calls prove the API. Use real input
  (a real stream, file or job). On a headless host, **always `source ~/.cache/headless-browser/env.sh` in the same shell command before `pnpm verify` / `yarn verify` / Playwright** (otherwise Chromium fails on `libatk-1.0.so.0`).
- **RBAC & Mutation matrix (when access control is in scope):** use `ak-scenario` to enumerate roles (`admin` / `editor` / `viewer` / `restricted`), test both **view** and **mutation** per role against the configured access policy, and inspect backend logs to confirm actual behavior.
- **`NOT-TESTABLE` needs an observed fact**, quoted; caution, cost and "it would change data" are not
  facts. A run that finds nothing is suspect: doubt the instrument and the coverage, plant a defect.
- Report a row per function (WORKS / WORKS-DIFFERENTLY / BROKEN / NOT-TESTABLE), then side effects,
  writes performed, cleanup proof and what was not covered. Never paste customer data or print a secret.

## Rounds of a testing campaign

Detail: `method/07-verification.md` → _Rounds_. For a feature with roles and sharing, test in rounds:
R0 baseline (read-only), R1 API by role, R2 UI per role with screenshots, R3 failure and edge, R4 regression
with an old build. Per round:

- [ ] **One writer.** A lock names every writer, browser sessions and reviewers included. Records use the round's
      prefix `qc-<date>-r<n>-<k>`.
- [ ] **Baseline by ids** (archived items too) before writing; diff by id after, not by keys or counts.
- [ ] **Done as a number**, reported as reached/target (cells, screenshots read, duplicate md5 = 0).
- [ ] **Controls that can fail:** a planted real wrong state whose NAME is in the FAIL list (an exit code alone
      proves nothing on a baseline that already fails); a flipped expectation proves only the harness; an old
      build that must stay red.
- [ ] **Instrument:** wait for a settled marker before any absence assertion (never a sleep alone); the account
      asserted from the DOM, not an avatar letter; screenshots show text, are read, md5-checked; strict parsing (no
      `{}`/`[]` for a bad body); a request-count guard per cell; UI writes logged by a response hook; the original
      value recorded before any write.
- [ ] **Mocked cells** counted apart, each with what it cannot prove. `NOT-TESTABLE` = a quoted fact ("that account
      or tenant is unavailable" counts when you quote the answer).
- [ ] **Persistence:** evidence, ledgers and scripts not in `/tmp` (a restart wipes it): a per-round directory outside the repo, scripts committed, a `handoff.md` line after every block.
- [ ] **Report:** table, tally, controls output, baseline diff, write ledger, cleanup counts, not covered.
