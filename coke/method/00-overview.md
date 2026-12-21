# The method in one page

## The problem it solves

An LLM session has no memory beyond its context. Contexts get compacted, sessions end, several
sessions work on one machine at once, and sub-agents start with nothing. Left alone, each of them
re-derives the state from chat fragments, trusts numbers that were true yesterday, redoes finished
work, waits for a "go" nobody will type, or reports "done" for something that never landed.

The method makes **continuity a property of the repository and the tracker, not of a conversation.**

## Five pillars

| Pillar | In one line | File |
| --- | --- | --- |
| **Documents in layers** | a short always-loaded rule file, a page of past mistakes, everything else read only when needed; rules, decisions, measured state and live state kept apart | [02](02-document-architecture.md) |
| **State lives in the tracker** | GitLab issues with exactly one status label, a board whose columns are those labels, a `Status:` note on every change, a `handoff` issue per stream of work | [04](04-issues-and-board.md), [08](08-resume-and-handoff.md) |
| **Roles with a merge key** | owner decides, coordinator briefs and merges, implementers do one issue each, reviewers only read | [03](03-roles.md), [05](05-coordinator-loop.md) |
| **Briefs carry measurements, not conclusions** | every brief is self-sufficient: goal, facts with their commands, done-criterion as a number, out of scope, authorisation | [06](06-briefs-and-subagents.md) |
| **Nothing is trusted until it can fail** | a check is proved by planting the error it should catch; every number carries the command and commit; reports are checked, not read | [07](07-verification.md) |

## The loop

```
owner goal
  -> PM/coordinator measures, writes the issue (status::todo, priority, area, done-as-a-number)
  -> coordinator briefs an implementer (status::in-progress + Status: note)
  -> implementer: own worktree off the base branch, one branch, one MR, gates, report incl. NOT COVERED
  -> coordinator checks the report against commands (status::review)
  -> independent read-only review when a gate, baseline or auth layer changed
  -> merge pinned to the full SHA, pipeline green on that head
  -> confirm the content landed, close the issue (status::done), handoff note if work continues
```

Every arrow leaves a trace in GitLab, so the next session reconstructs where the loop stands with a
few commands ([08](08-resume-and-handoff.md) → _Resume_).

## The rule under all the others

**Proving an adjacent thing is not proving the thing.** A green typecheck proves imports resolve,
not that the page renders; an exit code proves a process ended, not that the check saw the error;
a merged MR proves a merge, not that its content is on the branch. Before writing "so this
means…", check that you measured *that*.

## Reading order for this kit

00 (this) → 01 principles → 02 documents → 04 issues → 05 coordinator loop → 06 briefs → 07
verification → 08 resume/handoff → 03 roles (reference) → 09 onboarding a repo → 10 pitfalls.
