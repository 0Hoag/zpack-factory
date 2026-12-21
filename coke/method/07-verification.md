# Verification

## Prove the check can fail

Plant an error of the same kind, in the same place, and require **both**:

1. a failure (non-zero exit), and
2. an output only a real detection prints: the planted identifier, the rule's name, the refusal
   message. Not `Error`, not a cross mark.

A stack trace exits non-zero, so does a typo in the command, so does a missing dependency:

```
real detection (names the planted key)    exit 2    matches   -> control alive
a guard mutated until it threw            exit 1    no match  -> control DEAD
a command that does not exist             exit 127  no match  -> control DEAD
```

Plant in a throwaway worktree so there is nothing to restore. **Never undo a plant with
`git checkout -- <path>`**: it also deletes uncommitted work, including the patch under test (this
happened three times in one project, twice to the person who had written the warning).

Every new gate comes with a control. Keep a command that runs all controls and reports
`N alive, 0 dead`; CI runs it.

## A broken instrument answers uniformly

A `0` from a new command needs a positive control: test it on a case you know matches. Examples that
looked like results:

- a regex using `\s` and `\b`, which macOS `git grep -E` does not support, reported "0 explicit
  `any`"; the real figure was 53 lines;
- a bare `tsc --noEmit` against a solution-style `tsconfig.json` typechecks nothing and exits 0;
- a verification script without `--base` screenshots the deployed app, not the branch;
- an element screenshot that scrolled and dropped the hover being measured made before and after
  byte-identical.

- `grep a b && echo LEAK || echo clean` printed `clean` for a leak scan whose `grep` had failed on a
  bad path: exit 2 falls into `||`. Branch on the exit code (0 match, 1 none, 2 or more error) and
  run the scan once on a planted match;
- a test account with one role and every plan flag on cannot show a viewer or a lapsed plan, so a run
  without those states reported "all clean".

Use POSIX classes (`[[:space:]]`), print what you branch on, and `cd` into a throwaway tree with a
loud failure if that fails: an `&&` chain that breaks at `cp` runs the next command in the real
repository.

## Classifying an error

Read the body and the headers before naming a cause, and change one variable at a time. A missing
token gives 401, not 403; a body naming an allowlist comes from a gateway; a `server:` header names
the component that answered. A 404/405 from a shared backend on a route the reference client has is
a backend gap, not a client bug: file it in the backend's project.

## Measured state

- `[M]` measured: command and commit given. `[?]` unverified. `[X]` retracted, kept so it is not
  re-quoted.
- The status file's header names the commit its figures come from; if that is not the tip of the
  base branch, re-run before quoting.
- A corrections table can itself be wrong: mark, never swap a number silently.

## Evidence for "nothing changed"

For work declared mechanical (a move, a rename, an extraction): record the same evidence on the base
commit and on the result (the same routes, the same API call set, no new console or log errors). A
difference is a bug in the move, not a feature.

## Testing a live system: everything, for real

A tester exists to find what is broken. A check that stays on the surface finds nothing, and a
user finds the rest later. So:

**The owner sets the limits; the tester sets none.** The owner states the boundary once, in the
brief's `SCOPE` line, in their own words (the usual one: write only on records you create, named
`qc-…`). Everything inside it is authorised and is done for real: create, edit, delete, start, stop,
send, test, upload, publish real input, run real jobs, add and remove users, change a setting (read
the old value first, restore it at the end), issue and revoke credentials, trigger the third-party
call the feature itself makes. A tester does not add "read-only by default", "no side effects", "at
most one", "I avoided X because it might ...". A side effect is recorded, not avoided: list it in the
report ("side effects": emails, third-party calls, rows that cannot be deleted). Do not warn the
owner about it and do not ask again once the scope is given.

**Coverage comes from an inventory, not from memory.** Write down every function the product
exposes (each screen, tab, button, menu item, form field and option, endpoint, state transition,
role, plan flag, error code) before testing, and test every row. A row is done when you did it for
real, read the request the UI sent, read the result back with a fresh GET, looked at the screen,
and exercised its error path, its empty state and its refresh behaviour. The report is a table with
one row per function.

**Go past the happy path.** Boundaries (empty, 1, max, max+1), long and non-ASCII names, duplicates,
wrong types, double click, reload in the middle of an operation, back button, an expired or revoked
session, two tabs, a failing or slow server, a state the UI should refuse and one it should allow,
the same action through the UI and through the API, and the same screen as every role and plan
state. When the test account has one role or one plan, reach the others by rewriting the response
in the browser (`page.route`) and mark the row "mocked".

**Use the real UI for a UI claim.** Calling the API with the console's token proves the API. Drive
the browser (the project's verify script), look at the screenshot, read the network list. An empty
page with one 200 is a redirect, not a verdict.

**Use real input.** Publish a real stream, run a real job, upload a real file, use a public sample
file or a public playground service. A function that was only clicked with nothing behind it is not
tested.

**`NOT-TESTABLE` needs an observed fact**, quoted: "the server answers 400 `url_blocked` for a
non-public host", "the account has no second user", "the gateway has no route for it". Caution, cost,
"I was not sure it was allowed" and "it would change data" are not facts. Say what you could not do
and what would unblock it.

**A run that finds nothing is suspect.** Doubt the instrument and the coverage first (see
_A broken instrument answers uniformly_), and plant a defect to see the run catch it.

Verdicts: `WORKS` (did it, it persisted, read back equal, errors shown), `WORKS-DIFFERENTLY` (works,
differs from the reference: say how), `BROKEN` (wrong, data lost, silent failure, crash), `NOT-TESTABLE`
(the fact). Never paste customer or employee data into an issue, an MR or a screenshot, and never
print a secret (assert that a reveal-once value is present, do not print it).

## Rounds: testing a feature across API, UI and failure

A feature with roles and sharing (who may see, change, grant) is too wide for one pass. Run it as
rounds, each with its own number to reach and its own controls. Measured on a sharing/IAM feature,
staging, 3 Nov 2026.

| Round | What | Done as a number (examples) |
| --- | --- | --- |
| R0 baseline | read-only: snapshot of every record the later rounds will touch, the accounts and roles in use, the inventory | snapshot rows = inventory rows; accounts reachable `n/n` |
| R1 API by role | every endpoint x every role, allowed and forbidden, with a fresh GET after each write | cells run = endpoints x roles; each forbidden cell answers the documented 4xx and leaves the read-back unchanged |
| R2 UI per role | every screen and action as every role in the real browser, a screenshot per cell | screenshots read = cells; zero duplicate md5 |
| R3 failure and edge | forced 4xx/5xx/429/503, double submit, reload mid-write, expired session, two tabs, boundaries, non-ASCII | rows run = rows listed; every error state seen on screen |
| R4 regression | after the fixes, R1-R3 again on the fixed build, and on an **old build** as a control | old build still fails the planted rows by name; fixed build fails none |

**One writer at a time.** Rounds that write run one after another, never together. Keep a lock
(an issue note or a file the brief names) listing every writer: the round's runner, any browser
session logged in with the test accounts, and any reviewer that reads state another round flips
(a reviewer reading "who can see X" while R3 revokes access sees a false defect). Release the lock
in the report. Each round creates records under its own prefix (`qc-<date>-r<n>-<k>`), so cleanup
and attribution are a filter, not a guess.

**Baseline by ids, not keys.** R0 stores the set of ids (including archived, hidden and soft-deleted
items) and the settings it will touch with their old values. After each round compare by id: a
record that vanished, a changed value, an extra record without the round's prefix are findings. A
comparison of top-level keys or counts misses a swap.

**Controls per round, each able to fail.**
- Plant a row you know is wrong (a real wrong state: a grant the role must not have, a record the
  list must not show). The report must name the planted row in its FAIL list. An exit code alone
  proves nothing on a baseline that already fails: it was already non-zero.
- Flipping an expectation (assert 403 where 200 is correct) proves the harness reports a mismatch,
  not that a row catches a real fault. Do it only as the second control; the first is a real wrong
  state.
- Keep an old build that has the defect. R4 requires it to stay red on the rows it should fail; if it
  goes green, the instrument lost the ability to see the defect.

**Instrument rules** (each cost a wrong verdict):
- Wait for a settled marker before any absence assertion ("no such row", "empty state", "button
  gone"): the data rendered, or the request answered (`waitForResponse`). A fixed sleep alone passes
  while the page hangs. Sleep may follow the marker, never replace it.
- Assert who is signed in from the DOM (the account's name or email shown in the profile menu),
  never from an avatar letter: two accounts share an initial.
- A screenshot must show text. Check the file is not blank and fonts are installed (a missing font
  renders boxes or nothing). **Read** every screenshot you cite; an unread screenshot is `[?]`. Run
  `md5sum` over the set: two names with one hash are one screenshot saved twice, i.e. one cell
  missing.
- A script that turns an unparseable or error body into `{}` or `[]` passes falsely. Parse strictly,
  fail on a non-JSON body, and print the status next to every verdict.
- Count requests per cell and fail a cell over its budget: a refetch loop or a permission fan-out
  shows as a count long before it shows as a slow page.
- Log every write from a response hook in the browser context as well as from the API client. A
  ledger fed only by the API client misses what the UI sent, and cleanup then misses it too.
- Record the original value before any write that was not planned (a setting touched while
  diagnosing); a restore without a recorded original is a guess.
- A retry that re-posts a create after an ambiguous answer (503, timeout) can create twice. Test it,
  and read back the count.

**Where a round keeps its work.** Never in `/tmp`: a service restart wipes it (measured: a round died
half done, with its screenshots, ledgers, md5 registry, scripts and browser libraries gone). Evidence
(`shots/`, `results/`, the write ledger, the md5 list, `handoff.md`) goes in a persistent per-round
directory **outside every repository checkout** (mode 700: it is live-system data and must not be
committable); the round's scripts are **committed** in the repository (no secrets, no live data);
tools the round installs (browser libraries, fonts) go in a persistent directory too. After **every
block** append one line to `handoff.md`: what finished, what is next, and which writes on the live
system still need cleaning. Another session resumes from that line. After the round copy only the
result tables into the docs; screenshots are live data and are never attached.

**Mocked cells are a separate class.** A response rewritten in the browser (`page.route`) reaches a
role or state the account lacks. Count them apart from real cells, and write beside each what it
cannot prove: the server's real answer, persistence, the permission check itself. "Mocked: UI shows
the viewer layout" is not "a viewer cannot write".

**NOT-TESTABLE** keeps the rule above: a quoted observed fact. "That tenant/account is unavailable"
is such a fact when you quote what the sign-in or the API answered.

**Report per round:** the table (WORKS / WORKS-DIFFERENTLY / BROKEN / NOT-TESTABLE, mocked marked),
the tally against the round's number, the controls with their output (planted row named in the FAIL
list; old build red), the baseline diff by ids, the ledger of writes (API and UI), cleanup proof by
counts (created `n`, deleted `n`, remaining `0` or listed with the reason), side effects, and what was
not covered. An independent reviewer re-checks each round before the next starts
(`05-coordinator-loop.md` → _A testing campaign_).
