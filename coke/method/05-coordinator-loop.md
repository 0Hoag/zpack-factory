# The coordinator loop, one full cycle

The coordinator turns issues into merged MRs without doing the typing, and holds the merge key. It does not run builds, tests,
live probes or edits itself: each separate piece of work goes to a sub-agent in its own context, several in parallel when
the files do not overlap, so the coordinator's context stays small enough to hold the whole stream.

## Your first five minutes, every session

Run these before reading anything. They answer "what is going on" faster than any document.

```bash
# 1. Is anyone waiting for you? Sub-agent reports arrive as notifications or in a queue; read them
#    first. An empty agent list does NOT mean nobody is working.

# 2. Where is the base branch, and is it green? (the run on the BRANCH, not on an MR)
git fetch origin && git log origin/$BASE_BRANCH --oneline -5
glab ci status --branch $BASE_BRANCH

# 3. What is open, who is touching what, what did the last session hand over?
glab mr list                                   # then: glab mr diff <n> --raw | grep '^+++ '
glab issue list -l $STATUS_DOING
glab issue list -l $HANDOFF_LABEL              # read the last note of each

# 4. Is the tracker honest?
scripts/factory/audit-issues.sh

# 5. What do the numbers say today? (in YOUR worktree)
<install> && <the project's gates>
```

Skipping step 1 once cost a full duplicate of two agents' work.

## The cycle

**1. Measure before you write the issue.** Not "A and B import each other": which lines, in which
direction, with the command. A cycle breaks only when one direction reaches zero; adding up what
you hope to remove is how "9 cycles" became 6.

**2. Open the issue** with what you measured and how, what is out of scope, and what "done" looks
like as a number. `status::todo`, a priority, an area.

**3. Check nothing else touches the same files.** Two MRs that both lower a baseline conflict: the
second rebases and regenerates the baseline with the tool, never by hand-merging JSON.

**4. Mark it and brief.** `scripts/factory/issue-status.sh <n> in-progress "dispatched to <agent>, branch
<b>"`, then a brief from [`../briefs/implementer.txt`](../briefs/implementer.txt). Then stop: do not do
the same work in parallel while you wait.

**5. When the report arrives, check it, do not read it.**

| They say | You check |
| --- | --- |
| "typecheck / build clean" | the project's own command, on their head, exit 0; a bare tool call may check nothing |
| "verified" | against which base, which account, how many calls; the screenshot or the log |
| "the gate / control passed" | did it change anything? the plant controls still report 0 dead |
| any number | measured on this commit, or copied from an old issue? re-run it |
| "no behaviour change" | the same routes / requests before and after, no new error |
| "merged" | the MR's files are on the target's tree; CI on the target is green |

Spot-check one or two figures yourself. It takes a minute and has caught something nearly every
time.

**6. Independent review** for anything that adds or changes a gate, a baseline, a codemod, or the
HTTP/auth layer: a read-only reviewer in its own context ([`../briefs/reviewer.txt`](../briefs/reviewer.txt)).
A reviewer that could not run commands gives reasoning only: treat its findings as `[?]` until you
reproduce them; say which you rejected and why.

**7. Merge pinned to the full SHA, on a green head.**

```bash
sha=$(glab mr view <n> -F json | jq -r .sha)     # or: git rev-parse origin/<branch>; never shorten
glab ci get --merge-request=<n>                  # green on THAT head, not on an earlier push
glab mr merge <n> --squash --sha "$sha" --remove-source-branch   # --sha refuses if the head moved
```

If the project auto-merges green non-draft MRs (a CI `auto_merge` job), agents open MRs as drafts
and the coordinator marks them ready once the review is clean.

Merge once you have verified it (`method/01` §13): no per-MR question while you are coordinating that work. A red or missing pipeline: delegate the fix or report it in one line and continue; nothing else needs asking.

**8. Confirm the content landed**, not the commits: `scripts/factory/check-landed.sh <target> <branch>`.
A squash merge creates a new commit, so `git log target..branch` lists the originals every time and
means nothing. Then run the tests **on the target's tip**: another commit may have broken what you
merged. If the MR changed CI, read the run log on the target and confirm the new step ran.

**9. Close the loop.** `scripts/factory/issue-status.sh <n> done "merged !<m> as <sha>"` (closes the issue;
needed by hand whenever the target is not the default branch), update the status file if a figure
moved, leave a handoff note if the stream continues. The implementer already removed its worktree when it opened the MR; run
`scripts/factory/prune-worktrees.sh --apply <repo>`: it removes the merged worktrees and their local branches. Then
`scripts/factory/branches.sh`: it prints nothing when no stale branch is left on the remote (`--delete` removes them).

## Send it back instead of merging when

- a control cannot fail, or was not actually run;
- a number has no method behind it, or was measured on another branch;
- a claim about the running system has no run behind it;
- an acceptance criterion was dropped without being reported unmet;
- scope grew past the brief without a word;
- the MR names no issue, or touches a file another open MR is changing without saying so.

Sending an MR back twice is cheaper than one wrong number in a baseline that then gates everything.

## Order and size

One unit of work per MR (one module move, one issue). Before a change that should not alter
behaviour, record the evidence on the base commit; after it, record the same evidence again. A
difference is a bug in the change.

## A testing campaign

When the work is to test a feature wide (API, UI, failure), not to change it. Rounds, controls and
instrument rules are in [`07-verification.md`](07-verification.md) → _Rounds_; this is the coordinator's part.

1. **Inventory first, from the code.** An architect ([`../briefs/architect.txt`](../briefs/architect.txt), Mode B) lists
   every endpoint, role, permission, state and error path by reading the code at the base. A designer
   lists the user journeys and screens per role. A reviewer cross-checks the inventory against the code
   and the journeys and names what is missing. Test nothing before the inventory has survived that.
2. **Rounds R0 to R4, one writer at a time.** Write the lock naming every writer before a round starts
   (the runner, browser sessions on the test accounts, reviewers reading flipping state); release it in
   the round's report. Do not start the next round on a writer's word: an independent reviewer
   ([`../briefs/reviewer.txt`](../briefs/reviewer.txt), verification-report mode) re-checks it first.
3. **Fixes between rounds, not during.** Batch what a round found into issues and MRs (one defect per
   issue, the failing row and request in it). Do not fix in the middle of a round: the build under test
   must not move.
4. **Re-check every fix MR on its head merged with the base**, not on its own branch: the gates, the
   tests, a boot/smoke check (the app starts and the first screen loads), and the defects you plant
   yourself, restored byte-identical afterwards (`git diff` empty on the planted files). Then merge as
   in step 7.
5. **Review fixes with the architect** on the same head (request loops, double submit, one source for
   names: `briefs/architect.txt`, re-review of fixes) and send findings to the implementer **by
   resuming the same session** (cheaper, and it keeps what it learned), not a new one.
6. **A sub-agent that stops early** (a long wait, a round half done) is nudged in its own session:
   "Do not end your turn. Wait inside the turn with a blocking loop (`until <condition>; do sleep 30; done`
   with a deadline). Never `pgrep -f`: it matches its own command line and never ends." Check the
   condition by a pid or a file, not by a process name.
7. **R4 last**, on the merged build, with the old-build control. Close with one table of all rounds,
   the baseline diff, cleanup counts, and what was not covered.
