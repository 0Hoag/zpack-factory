# Prompt Cookbook

Ready-to-use prompts for running a repository with the `coke` kit (the "factory method").
Copy a prompt, fill in the `<placeholders>`, and send it to your agent.

## Contents

- [Before you start](#before-you-start)
- [Prompting principles](#prompting-principles)
- [1. Start of a session](#1-start-of-a-session)
- [2. Hand off a piece of work](#2-hand-off-a-piece-of-work)
- [3. Do a small task directly](#3-do-a-small-task-directly)
- [4. When a fix keeps failing](#4-when-a-fix-keeps-failing)
- [5. Onboard a new repository](#5-onboard-a-new-repository)
- [6. Independent review](#6-independent-review)
- [7. End of a session](#7-end-of-a-session)
- [The four ideas to remember](#the-four-ideas-to-remember)
- [Notes](#notes)

## Before you start

**For a new agent session reading this folder:**

| Path | What it is |
| --- | --- |
| `coke/` | The method kit: documents, skills, agent roles, templates and scripts for running a repository with LLM sessions without losing context. Start with `coke/README.md` and `coke/method/00-overview.md`. |
| `PROMPTS.md` | This file. |

The core idea: **work state lives in the tracker, not in the chat.** GitLab issues carry exactly one status label, a board mirrors those labels, every change gets a `Status:` note, and each stream of work has a `handoff` issue.

The rule under all the others: **proving an adjacent thing is not proving the thing.** A "done" report is only trustworthy when it names a command that proves it and that check could have failed.

**Requirements**

- The `factory-*` skills must be installed where your agent loads skills. Run `./install.sh` (GitLab) or `./install.sh --github`, or install the plugin; see the top-level `README.md`.
- They work fully only in a repository that has been onboarded (GitLab, or GitHub with the `github` flavour): it has `AGENTS.md`, `FIVE-MINUTES.md` and `.factory.env`. For a repository that has not, run the prompt in [section 5](#5-onboard-a-new-repository) first.
- The scripts need `bash`, `jq` and `glab` (GitLab) or `gh` 2.48+ (GitHub).

On GitHub read "PR" for "MR": `factory-review on PR #<n>`, `Use fix-bug ...` and every other prompt below stay the same.

## Prompting principles

1. **Name the skill** in the prompt.
2. **State the goal and define "done"** as a command or a number, not a feeling.
3. **Say how far the agent may go.** The skills carry an `AUTHORISED` section, so the agent will not stop to ask for a "go".
4. **Bracket every session**: `factory-resume` first, `factory-handoff` last. These are the two steps agents forget most.
5. **Challenge every "done"**: ask which command proves it, and whether that check could fail.

## 1. Start of a session

Use this at the start of every session, and again right after a context compaction.

```text
Use factory-resume. Rebuild the real state from GitLab and the repository, then report: base branch, pipeline status, open MRs, in-progress issues and the latest handoff. Change nothing yet.
```

## 2. Hand off a piece of work

You act as the coordinator; the agent briefs sub-agents, checks their reports and merges.

```text
Use factory-coordinate. Goal: <one sentence>.
Done when: <a command or number, e.g. "test X passes and the pipeline is green">.
Out of scope: <what must not be touched>.
Create the issue, brief an implementer, check its report with commands, and merge pinned to the full SHA once the pipeline is green. Do not stop to ask for a "go".
```

## 3. Do a small task directly

Skip the coordinator for small, self-contained work.

**Fix a bug**

```text
Use fix-bug for this defect: <symptom and how to reproduce it>.
Before coding, restate the requirement in your own words and list your assumptions and any ambiguities. Find the root cause before changing anything. End your report with a "NOT COVERED" section.
```

For a new feature use `add-feature`; for restructuring without behavior change use `refactor`.

## 4. When a fix keeps failing

Use this after two failed attempts at the same symptom.

```text
This issue has been "fixed" twice and is still broken. Stop patching. Write down: (1) the one sentence every attempt assumed, (2) evidence for why each attempt failed, (3) an observation that would come out differently if that assumption were false. Run that observation first. Then fix only this symptom, leave unaffected behavior alone, and verify against the original requirement.
```

## 5. Onboard a new repository

```text
Use factory-onboard on this repository. Survey it read-only first. Then, in a worktree, add the documents from measured facts and open one docs MR. Do not merge the setup MR yourself.
```

## 6. Independent review

```text
Use factory-review on MR !<number>. Read-only. Look for false passes, controls that cannot fail, workflows that break on a clean runner, and [M] claims that do not reproduce. Report a findings table with evidence.
```

## 7. End of a session

```text
Use factory-handoff. Write the note with the headings DONE, IN FLIGHT, NEXT, BLOCKED ON and NOT COVERED on the handoff issue.
```

## The four ideas to remember

1. **Restate before coding**: goal, assumptions, ambiguities.
2. **Find the root cause before fixing.** After two failed fixes, test the shared premise.
3. **Ask for the proving command** whenever an agent says it is done.
4. **Write a handoff** at the end of every session.

When an agent keeps repeating a mistake, look for the matching rule in `coke/method/10-pitfalls.md`.

## Notes

- These prompts were written from each skill's description and have not been run against a live repository. If one does not trigger the intended skill, adjust the wording.
- Skill and file names refer to the `coke` kit in this folder.
