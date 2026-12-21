---
name: Handoff
about: State of a stream of work for the next session
title: ""
labels: "handoff,status:in-progress"
---

Stream of work: <!-- one line -->. Kept open while the stream lives.
**The last note is the current state.** Post notes with `scripts/factory/handoff.sh <n> <file>`:

```
Status: handoff <YYYY-MM-DD> by <session / role>
DONE        what merged (PR #n, sha), what was verified and how
IN FLIGHT   branches with commits, open PRs, worktrees still on disk (should be none)
NEXT        next steps in order, each with the command that starts it
BLOCKED ON  what only the owner or another team can do, with its issue
NOT COVERED what was skipped and why
```

/label ~handoff ~"status:in-progress"
