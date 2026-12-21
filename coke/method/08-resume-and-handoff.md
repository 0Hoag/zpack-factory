# Resume and handoff

## After a compaction, or at the start of any session

1. Which hat are you wearing? Read the sub-agent report queue first.
2. `git fetch origin && git log origin/<base> --oneline -5`; `glab ci status --branch <base>`.
3. The last note of every `handoff` issue: `glab issue list -l handoff`, then `glab issue view <n> --comments`.
4. Open MRs and `in-progress` issues: `glab mr list`, `glab issue list -l <status-in-progress>`.
5. `FIVE-MINUTES.md`, again.
6. The status file, with its `[M]`/`[?]`/`[X]` marks; re-run before quoting.

Do not re-derive what is already reported, and do not trust what you remember: status you remember
is status you have not checked.

Two rules that close the most common leaks:

- **A branch with commits and no MR is lost work.** Push it and open a (draft) MR before anything
  else.
- **A session that reports "done" with no merged MR is not done.**

## Handoff issues

One open issue per **stream of work** ("Networking: VyOS NAT and status", "Agent setup and docs"),
labelled `handoff`, kept open while the stream lives. The **last note is the current state**. A
session that ends, is about to be compacted, or hands work to another writes a note:

```
Status: handoff <YYYY-MM-DD> by <session / role>
DONE        what merged (MR !n, full or short sha), what was verified and how
IN FLIGHT   branches with commits, open MRs (draft or not), worktrees still on disk (should be none)
NEXT        the next steps, in order, each with the command that starts it
BLOCKED ON  what only the owner (or another team) can do, with the issue that tracks it
NOT COVERED what was skipped and why
```

`scripts/factory/handoff.sh <issue> <file>` refuses a note that lacks any of the five headings.

Why an issue and not a file or the chat: chat is lost at compaction; a file in the repository is
read only by sessions on that branch and changes the prompt-cache prefix when edited; an issue note
is visible to every session, every person and every branch, and is timestamped.

## Compacting on purpose

Cost grows with the size of the context, because every request re-sends it. Measured on the opencode host
(2 Nov 2026, 8,715 assistant turns in 109 sessions): 2,651 turns ran with 300k tokens or more of context and
carried 43.6% of the cost, at 0.065 per turn on average against 0.025 (50 to 100k), 0.032 (100 to 200k) and
0.042 (200 to 300k); turns under 50k averaged 0.055 because they include the first turns of a session, which
write the cache (`cost` as the API reports it, unit not verified). The largest sessions compacted rarely: one coordinator ran 1,228 turns above 300k with
4 compactions in 1,983 turns.

Compacting replaces the history with a summary, so detail can be lost. Do it in this order:

1. **Stop at a natural point**: an MR just merged or just opened, never in the middle of a step.
2. **Close the leaks and write the handoff note first** (`factory-handoff`). The state must already be
   in GitLab when the summary is made.
3. Compact.
4. **Run the resume steps above**, and trust what they show over the summary.

The point to compact at is a starting value, 200k to 300k tokens, not a measured optimum. One compaction was
checked end to end (a session compacted, then woken with a note: it did the task and reported correctly);
the other 13 were not examined. Re-measure cost per turn and how often a session re-asks or redoes work
after a compaction, and move the number.

A sub-agent is not compacted by anyone, so it must not need it: give it one unit of work (see
[06](06-briefs-and-subagents.md), _Cost and the prompt cache_).

## What goes where at the end of a session

| Thing | Where |
| --- | --- |
| a decision the owner made | the roadmap's dated decisions table (and the issue it came from) |
| a mistake that cost time | a new `FIVE-MINUTES.md` item with `Cost:` and `Check:` |
| a figure that moved | the status file, `[M]` with command and commit |
| the state of one issue | its labels plus a `Status:` note |
| the state of a stream | a handoff note |
| work not pushed | pushed, with a draft MR |
