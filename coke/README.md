# coke (the factory method): a reusable way of running a repository with LLM sessions

A kit for setting up any repository so that LLM sessions (and people) can pick the work up and
continue it **without the previous conversation**: through GitLab issues and a board, a
coordinator, implementer and reviewer agents, and a small set of documents that say what to read,
what never to do, and how to find the real state.

It was extracted from two production repositories, where the method was built and corrected through real incidents. Their names are removed here; "project A" and "project B" in the method documents refer to them.

Everything here is generic. Project-specific facts (gates, URLs, accounts, label names) go into the
target repository, never into this kit.

## Use it

**On a new or existing repository**

1. Read [`method/09-onboarding-a-repo.md`](method/09-onboarding-a-repo.md): survey first, adapt, one MR.
2. Create a worktree of the repository off its base branch, then
   `scripts/apply.sh <worktree> --with-scripts`. It copies `templates/`, `.factory.env` and the scripts
   (as `scripts/factory/`). It never overwrites: an existing file gets a `<file>.factory` beside it to
   merge by hand. It ends with the list of `{{PLACEHOLDERS}}` left.
3. Edit `.factory.env` (project, base branch, label names) and fill every placeholder from measurements.
4. `scripts/factory/bootstrap-gitlab.sh` shows the labels and board lists it would create; `--apply`
   creates them (additive only).
5. Open one MR with the docs. Do not merge your own setup MR.

Or hand the whole job to an agent with [`briefs/onboard-repo.txt`](briefs/onboard-repo.txt).

**On the opencode host, once** (so agents act on their own and keep their role after a compaction)

```bash
{ sed -n '1p' templates/GLOBAL-AGENTS.md; echo; sed -n '/^## Autonomy/,$p' templates/GLOBAL-AGENTS.md; } > ~/.config/opencode/AGENTS.md
scripts/audit-compaction.sh --min-compactions 1      # read only: compactions, re-reads of the rules, idle stops ending on a question
```

`~/.config/opencode/AGENTS.md` is in the system prompt of every session in every directory, so it survives a
compaction (rules kept in the chat or in a skill the model must remember to load did not: `method/10` pitfalls 48
and 49). opencode re-reads it before the next prompt, so running sessions get a change without being woken.
For a session that already lost its hat, `sessions.sh nudge <id> --file briefs/nudge-reorient.txt --resume`.

**Every day, in a repository that has it** (from the repository root)

```bash
scripts/factory/issue-status.sh 12 in-progress "started, branch fix/x"   # one status + the Status: note
scripts/factory/issue-status.sh 12 review "MR !40" --dry-run            # show, write nothing
scripts/factory/handoff.sh --template > note.txt                        # fill it, then:
scripts/factory/handoff.sh 30 note.txt                                  # refuses a note missing a heading
scripts/factory/handoff.sh --last 30                                    # what the next session reads
scripts/factory/audit-issues.sh --summary                               # prints nothing, exit 0, when healthy
scripts/factory/check-landed.sh <target-branch> <mr-branch>             # after a squash merge
scripts/factory/worktrees.sh                                            # extra worktrees, and which are safe to remove
scripts/factory/branches.sh                                             # prints nothing when no branch is stale or without an MR; --delete removes the stale ones
scripts/factory/worktrees.sh --remove <path>                            # last step once the MR is open; refuses unsafe, never forces
scripts/factory/prune-worktrees.sh <repo>...                            # dry run; --apply removes converged (merged) worktrees
scripts/factory/sessions.sh                                              # opencode sessions on this server (running, idle, cost); read only
scripts/factory/sessions.sh nudge <id>... --text "..."                   # queue a note in those sessions; dry run, --apply sends
```

The scripts read `.factory.env` from the current directory (or `FACTORY_ENV`) and need `bash`, `glab`
and `jq`; they do not depend on the repository's language.

**Nudging opencode sessions** (`sessions.sh`; on the opencode host; needs `opencode` and `jq`, not `.factory.env` or `glab`)

```bash
scripts/factory/sessions.sh list --top                    # the sessions the sidebar shows; `sub` rows are subagents
scripts/factory/sessions.sh nudge <id> --file briefs/nudge-fetch.txt --resume           # dry run: prints what it would send
scripts/factory/sessions.sh nudge <id> --file briefs/nudge-fetch.txt --resume --apply   # sends
```

- Send only to top-level sessions. A subagent belongs to its parent session; `nudge` refuses it.
- A nudge wakes the session and it spends money. Measured 31 Oct 2026 on one session after it had been compacted
  (about 60k tokens read): compacting cost 1.32 and the nudge 0.14 (`cost` as the API reports it, unit not verified).
  Read `cost` before and after (`sessions.sh list --top --json`), and compact a long session before nudging it.
- `briefs/nudge-fetch.txt` asks for `git fetch --all --prune` and a five-line report, nothing else: no pull,
  checkout, push or deletes. The reply lands in the session; read it with
  `opencode api get /api/session/<id>/message` (newest first).
- Every test used `--resume`. Whether a queued note wakes an idle session without it was not tested.

**Tested** (29 Oct 2026, read-only and dry-run against `group/project-a`, project 229):
`issue-status.sh --dry-run` and its refusals (unknown status, missing note); `handoff.sh --last`,
`--dry-run`, and its refusals (missing heading, placeholders left, issue not labelled handoff);
`bootstrap-gitlab.sh` dry run (everything already exists); `audit-issues.sh --summary` (found 36 issues
with no status, 5 MRs naming no issue, 1 blocked issue without a `Status:` note: real findings);
`check-landed.sh` on an unmerged branch (exit 1), on identical branches (exit 0), on a deleted branch
(exit 0); `apply.sh` into a scratch repository with an existing `AGENTS.md`. `issue-status.sh` and
`handoff.sh` without `--dry-run`, and `bootstrap-gitlab.sh --apply`, are not yet run from this kit
(the same API calls were run by hand on six projects on 28-29 Oct).

## Map

| Path | What |
| --- | --- |
| [`method/`](method/) | the method, one topic per file, with the reason for each rule. Read `00-overview.md` first |
| [`templates/`](templates/) | the files a repository gets: `CLAUDE.md`, `AGENTS.md`, `FIVE-MINUTES.md`, `ROLES.md`, `ROADMAP.md`, `STATUS.md`, GitLab issue and MR templates; and `GLOBAL-AGENTS.md`, the host-wide rules (autonomy, hat, resume after a compaction) |
| [`skills/`](skills/) | the method as agent skills (`factory-resume`, `-issue`, `-handoff`, `-coordinate`, `-brief`, `-verify`, `-review`, `-onboard`, `-architect`, `-design-review`) for OpenCode and Claude Code; install by linking, see `skills/README.md` |
| [`agents/`](agents/) | pre-configured OpenCode agents (`architect`, `business-analyst`, `designer`, `reviewer`, `security`, `verifier`); install by linking, see [`agents/README.md`](agents/README.md) |
| [`briefs/`](briefs/) | briefs to copy: implementer, reviewer, verifier, architect, designer, onboarding a repository; `nudge-fetch.txt`, `nudge-cleanup.txt` and `nudge-reorient.txt` are the notes `sessions.sh nudge` sends |
| [`scripts/`](scripts/) | `lib.sh` (settings, scoped API, paging), `issue-status.sh`, `audit-issues.sh`, `handoff.sh`, `check-landed.sh`, `worktrees.sh`, `prune-worktrees.sh`, `sessions.sh`, `audit-compaction.sh`, `branches.sh`, `bootstrap-gitlab.sh`, `apply.sh` |
| `factory.env.example` | the per-repository settings the scripts and templates read |

## Rules for changing this kit

- A rule enters only with the incident that taught it (`method/10-pitfalls.md` keeps the list).
- Keep the templates short: `AGENTS.md` is loaded into every session, and every line costs on every
  request (`method/02-document-architecture.md`).
- Test a script change against a real project in dry-run before committing it, and say which.
