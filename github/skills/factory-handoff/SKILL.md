---
name: Factory handoff
description: LAST ACTION before a session ends, before a deliberate context compaction, or when handing work to another session - load it before you compact or say you are done. Writes the current state of the stream of work as a handoff note on its GitHub "handoff" issue (DONE, IN FLIGHT, NEXT, BLOCKED ON, NOT COVERED), so the next session continues without this conversation.
---

# Handoff: leave the state where the next session will look

Chat is lost at compaction. A note on an issue is seen by every session, person and branch, and is
timestamped. One open issue labelled `handoff` per stream of work; its **last note is the current state**.

Scripts: the repository's `scripts/factory/` if it exists, otherwise `<this skill's dir>/../../scripts/`.

## Steps

1. Close the leaks first: every branch with commits is pushed and has a PR (draft is fine); every merged
   PR's issue is `done`.
2. If a `project-manager` agent exists, invoke it to check the `handoff` issues board and align open/in-flight state before finalizing the handoff note.
3. Find the stream's issue: `gh issue list --label handoff`. None for this stream: create it
   (`gh issue create --title "Handoff: <stream>" --label "handoff,<in-progress status>,<priority>,<area>" --body-file body.md`).
4. Write the note from facts you checked in this session, not from memory:

```
Status: handoff <YYYY-MM-DD> by <session / role>
DONE        what merged (PR #n, sha), what was verified and how
IN FLIGHT   branches with commits, open PRs (draft or not), worktrees still on disk (should be none)
NEXT        the next steps in order, each with the command that starts it
BLOCKED ON  what only the owner or another team can do, with the issue that tracks it
NOT COVERED what was skipped and why
```

4. Post it: `<scripts>/handoff.sh --template > note.txt`, fill, then `<scripts>/handoff.sh <n> note.txt`
   (it refuses a note missing a heading or still holding template text). Delete `note.txt`.

## Before a compaction on purpose

Only at a natural stopping point (a PR just merged or opened). Do steps 1 to 4 first, compact, then run
`factory-resume`: what it shows wins over the summary. Reason and numbers: `method/08`, _Compacting on purpose_.

## Also, before ending

| Thing | Goes to |
| --- | --- |
| a decision the owner made | `ROADMAP.md` -> Owner decisions (dated) |
| a mistake that cost time | a `FIVE-MINUTES.md` item with Cost and Check |
| a figure that moved | the status file, `[M]` with command and commit |
| the state of one issue | its status label and a `Status:` note |

Never put a token, password or customer data in a note.
