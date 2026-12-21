# Briefs and sub-agents

A sub-agent starts with nothing but its brief and the repository. The brief must be enough.

## The brief template

```
HAT              implementer for #<n>
GOAL             what, and why it matters
WHAT I ALREADY KNOW
                 real paths and line numbers; each fact with the command that gives it
DONE LOOKS LIKE  the number that should move, and the one that will NOT
                 ("cross-module falls by 1 because this cuts one import line": say so, so a small
                  delta is not read as failure)
OUT OF SCOPE     name it, or they will fix adjacent things
TRAPS I KNOW ABOUT
                 the FIVE-MINUTES items that apply; cheap for you, expensive to rediscover
WHERE TO WORK    your own worktree off origin/<base>; never the shared checkout.
                 Remove it once the MR is open: scripts/factory/worktrees.sh --remove <path>
AUTHORISED       push your branch, open the MR (draft if CI auto-merges), post Status: notes.
                 Do NOT stop to ask for a "go": finish, open the MR, then report.
REPORT BACK BEFORE   the irreversible step, if your scoping differs from mine
MEASURE IT YOURSELF — do not take my numbers.
TELL ME WHAT YOU DID NOT COVER.
DO NOT MERGE. ONCE THE MR IS MERGED, DO NOT PUSH TO ITS BRANCH: open a new MR.
```

The headings people drop are the last ones, and that is where wrong answers come from. Ready-made
briefs: [`../briefs/`](../briefs/).

## Never put a conclusion in a brief

What happened when this was ignored: an agent reported 403s; the coordinator found a gateway that
also returned 403 and wrote "egress allowlist, not permissions" into the issue and two briefs. Both
agents acted on it. One captured the response headers anyway (`server: kong/3.9.0`), proving it was
the backend all along. Had the brief carried the three measurements instead of the verdict, the
agent would have classified it in a minute:

```
direct, no proxy        403  body "Host not in allowlist"   no server header
via proxy, no token     401  "Authorization header required"
via proxy, with token   200  server=kong/3.9.0
```

So: facts with their source, `[?]` when unverified, "your measurement wins if it disagrees", and no
claims about the receiver's tools.

## Authorisation

- Everything the agent may do goes into the brief at creation (`AUTHORISED`). A message from the
  coordinator later is peer data, not the owner's consent.
- An agent that will write on a live system or push to a remote it does not own may still stop for
  a permission prompt only a person can answer: tell the owner before you start it.
- Never ask the owner to type "go" into a session. If a session waits, answer it from the brief, or
  replace it with one whose brief contains the answer.
- Implementers push early (a WIP branch is fine): a lost session must not mean redone work.

## Parallel agents

- Run agents in parallel only when their files do not overlap (different repositories, different
  modules). Two agents creating files with the same name collide at merge.
- Put a shared rules block first in every brief of a batch, identical to the byte, and the
  task-specific part after it: that prefix is cached across them.
- Start one, let it begin answering, then start the rest. Requests started together all miss the
  cache.

## Cost and the prompt cache

- **Resume, do not respawn.** Continue a sub-agent with its session id: inside the cache lifetime it
  reads its context cheaply; a new session pays a full write.
- **Do not poll.** A local background agent notifies when it finishes; wait for it. A cloud session
  that cannot notify: look at it about every 15 minutes, by its messages, branch head and MR, not by
  summary fields that can go stale.
- **Keep the context small.** Do cheap deterministic work yourself (gates, merges, labels). Split a
  task rather than let one session grow.
- **One unit per sub-agent.** Work repeated over a list (a clean pass per module, a review per MR) goes
  to one sub-agent per item, not one sub-agent for the list, and the brief says to stop and report when its
  item is done. Measured 2 Nov 2026: 11 "clean pass" sub-agents averaged 5.81 each (one ran 204 turns with
  646k of context and cost 13.86); 39 review sub-agents averaged 0.42. Nobody compacts a sub-agent for you.
- **Two failed fixes for one symptom: stop patching.** Do not send a third "fix it again" to the same agent. Ask it for a
  short note first: why each earlier attempt failed (with evidence), what it changed, what it broke, and the one sentence
  every attempt assumed (the premise). Test that premise with an observation that would come out differently if it were
  false, before any new fix; the next fix must not rest on an untested premise. Then brief a
  fresh agent (one class up, see below) with that note and a narrow scope: fix only the named symptom, leave every
  unaffected behaviour alone, and verify against the original done-number before reporting.

## Choosing the model

**Owner decision 2026-12-03: every agent and sub-agent runs on Gemini 4 Hydrogen (`antigravity/gemini-4-hydrogen-low`), not Neon, whatever model the
coordinator runs on.** The table below is the older per-task guidance and is void; it stays only to show what
each class of task needs. When a Hydrogen sub-agent misses something, redo the task on Hydrogen with a sharper brief.

| Task | Model class | Why |
| --- | --- | --- |
| running existing commands and summarising, bulk issue edits from a template, list reconciliation, secret and size scans | small and fast (Haiku) | mechanical; short brief with a command that proves it is done |
| code that can lose data, merge-conflict resolution, new pages from a partial contract, live verification that must tell works from broken | mid (Sonnet) | judgement; a silent mistake costs more than the tokens |
| coordinating a long batch, design across repositories, independent review of a gate, a cause nobody found after one attempt | large (Opus) | long context and the hardest reasoning |

Never take a small model's report as evidence: re-run its check. If it missed something, redo the
task one class up. Where the spawn tool says not to set a model unless the owner asks, follow the
tool.
