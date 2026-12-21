# Document architecture

## The files and when they are read

| File | Read | Holds | Size budget |
| --- | --- | --- | --- |
| `CLAUDE.md` | auto-loaded by Claude Code | a pointer: read `AGENTS.md`, then `FIVE-MINUTES.md`; the one rule that must survive (e.g. "GitLab, use `glab`") | <= 8 lines |
| `AGENTS.md` | auto-loaded by most agent harnesses; every session | what the repo is, hosting and branches, gates, tracking rules in short, roles table, where to read next, hard rules, cache and model rules | <= ~200 lines |
| `FIVE-MINUTES.md` | before the first action and after every compaction | the mistakes made here, each `Cost:` + `Check:`; ends with "After a compaction" | one screen per item |
| `ROLES.md` | when the session is given a role | each role's loop, the brief template, issue and label recipes, audit commands | as long as needed |
| `ROADMAP.md` | when choosing what to do next, after compaction | dated owner decisions ("do not re-ask"), the ordered queue, open questions, the Resume commands | short; state is in GitLab |
| `STATUS.md` (or `REFACTOR-STATUS.md`) | when quoting a figure | measured state; every line `[M]` with command and commit, `[?]` or `[X]`; header names the commit | grows; goes stale fastest |
| `README.md` | humans; agents when the task needs product context | what the project is, how to run it | free |
| topic docs (`docs/…`, `scripts/README.md`) | only when the task needs them | reference: architecture, verification recipes, runbooks | free |

`AGENTS.md` and `CLAUDE.md` must not duplicate each other. When one tool reads `AGENTS.md` and
another reads `CLAUDE.md`, make `CLAUDE.md` the pointer.

## Split by how fast things change

```
rarely   rules            AGENTS.md, FIVE-MINUTES.md, ROLES.md
         decisions        ROADMAP.md -> Owner decisions (dated)
often    measured state   STATUS.md ([M] lines with their commands)
always   live state       GitLab: issues, MRs, pipelines, branches  (never copied into a file)
```

Putting fast-changing content into a slow file breaks two things: it goes stale while looking
authoritative, and it changes the prompt-cache prefix of every new session.

## Why size matters: the prompt cache

Every file a session reads stays in its context and is sent again with every request. The provider
caches a byte-identical prefix (tools, system, then messages) for about five minutes from the start
of the request: a read costs a small fraction of normal input, a write a little more than normal
input. Consequences:

- `AGENTS.md` and `FIVE-MINUTES.md` are in every session's prefix: one edit re-writes the cache of
  every new session. Edit them rarely and in one batch.
- Reading a 1,000-line `CLAUDE.md` on every request is the most expensive line in the budget. Move
  reference material out and link it.
- Resume a sub-agent within five minutes instead of starting a new one; start one agent, let it
  answer, then start the others with an identical shared block at the top of their briefs.

## Language

One language for every agent document across the organisation's repositories (English, by
decision of 29 Oct 2026). Quoted product strings, UI text and values a script matches on stay as
they are.

## What each `FIVE-MINUTES.md` item looks like

```
## N. <the mistake, as an instruction>

> Cost (<date>): what happened, what it cost, who caught it.

**Check:** the command or the habit that prevents it.
```

Items carried from another repository are marked "(carried from <repo>)". An item without a real
incident does not go in.
