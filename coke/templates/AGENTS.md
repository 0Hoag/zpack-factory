# AGENTS.md

Context for an LLM agent or a new developer working in this repository. Short on purpose: it says
where to start and what never to do; the detail lives in the files it points to. This file is
loaded into every session: keep it stable, put dates, counts and SHAs in `STATUS.md`.

## What this is

{{ONE_PARAGRAPH: what the project is, its stack, who uses it, what it talks to}}

## Git hosting and branches

GitLab `{{GITLAB_HOST}}`, project `{{GITLAB_PROJECT}}` (id {{PROJECT_ID}}). Use `glab`, never `gh`.
{{OTHER_REMOTES: e.g. "`controlplane` is a read-only production mirror: never push there." or delete}}

- Base branch: **`{{BASE_BRANCH}}`**. Branch from it, open MRs into it. Default branch: `{{DEFAULT_BRANCH}}`.
- Merge method: {{MERGE_METHOD}}, pinned to the full SHA: `glab mr merge <n> --squash --sha <sha> --remove-source-branch`.
- {{AUTO_MERGE: "CI job `auto_merge:mr` merges any green non-draft MR: agents open MRs as drafts." or delete}}
- **Merging:** the coordinator of the work merges after verifying it (pipeline green on the exact SHA, merge pinned, content as described,
  landed afterwards); it stops and asks for the cases in `method/01` §13.
- `Closes #n` closes the issue only for an MR into `{{DEFAULT_BRANCH}}`; otherwise close it by hand.

| Was (`gh`) | Now (`glab`) |
| --- | --- |
| `gh pr list` / `gh issue list` | `glab mr list` / `glab issue list` |
| `gh pr create` | `glab mr create -s <branch> -b {{BASE_BRANCH}} -t "<title>" -d "<body>" -y` |
| `gh pr merge` | `glab mr merge <n> --squash --sha <full sha> --remove-source-branch` |
| `gh pr checks` | `glab ci get --merge-request=<n>`; `glab ci status --branch {{BASE_BRANCH}}` |
| `gh pr diff --name-only` | `glab mr diff <n> --raw \| grep '^+++ '` |
| `gh api repos/...` | `glab api projects/{{PROJECT_ID}}/...` (always scope to the project) |

## Which session are you?

The owner gives you a role, or none. **If none, infer it from the task, say which, and proceed**; do not
wait to be assigned. Roles, their loops and the brief template: `ROLES.md`. Autonomy and the short list of
things you must ask about: `templates/GLOBAL-AGENTS.md` (installed as `~/.config/opencode/AGENTS.md`).

| You are | Start with |
| --- | --- |
| **PM**: the plan, the issues, `STATUS.md`; does not merge | `ROLES.md` → _PM_, then audit the issues |
| **Coordinator**: briefs agents, checks reports, merges pinned to a SHA | `ROLES.md` → _Coordinator_ |
| **Implementer**: one issue, one branch, one MR | your brief, then `ROLES.md` → _Implementer_ |
| **Reviewer**: read-only second opinion | `ROLES.md` → _Reviewer_ |
| **Architect**: read-only code-quality and reuse review, answers architecture questions | `ROLES.md` → _Architect_ |
| **Designer**: read-only UX/UI review on the real UI | `ROLES.md` → _Designer_ |
| **Verifier** (tester): tests every function for real, inside the owner's `SCOPE` | your brief, then `ROLES.md` → _Verifier_ |

One session may wear two hats; say which one you are acting as. Work in your **own git worktree**
off `origin/{{BASE_BRANCH}}`, never in the shared checkout, and remove it when the MR is open (Rules).

## Where to start

Every file you read stays in the context and is re-sent on every request. Read 1 and 2 now; the rest
only when the task needs them.

1. `FIVE-MINUTES.md`: mistakes already made here, each with its check. Again after a compaction.
2. `ROADMAP.md` → _Resume_: the commands that show the real state; _Owner decisions_ (do not re-ask).
3. `STATUS.md`: measured state, every line `[M]` with command and commit, `[?]`, or `[X]`.
4. `ROLES.md`: your role.
5. {{TOPIC_DOCS: architecture, verification, runbooks, one line each}}

## Skills (factory-*)

**First action: `factory-resume`. Last action (before you stop, compact on purpose or hand over): `factory-handoff`.**

Installed globally on the opencode host (`~/.config/opencode/skills`), not in this repository's `.claude/`. Load one with the
`skill` tool when the situation matches; do not wait to be told. If the skill is not available (another machine), the same
steps are in the files named under _Where to start_ and _Rules_.

| Situation | Skill |
| --- | --- |
| first action of a session, or right after a compaction | `factory-resume` |
| before ending, before a deliberate compaction, or handing work over | `factory-handoff` |
| creating an issue or changing its status | `factory-issue` |
| writing the brief for a sub-agent | `factory-brief` |
| before trusting a check, a number, an error diagnosis or "it merged" | `factory-verify` |
| read-only review of an MR (false passes, dead controls) | `factory-review` |
| back-end or front-end MR: one purpose in two places, wrong layer; or an architecture question | `factory-architect` |
| change a user sees: design spec before code, review after | `factory-design-review` |
| running the coordinator loop (dispatch, check, merge, close) | `factory-coordinate` |

## Commands and gates

```bash
{{INSTALL}}
{{GATES: each gate one line, exactly as CI runs it; measured once, with [?] and the reason if not}}
```

CI (`{{CI_FILE}}`) runs: {{CI_JOBS}}. **[M]** `{{CI_GREP_COMMAND}}`. Never make a job `allow_failure`
or manual to get green; never skip a gate. A gate comes with a control that proves it can fail.

## Tracking: GitLab issues

- Every open issue carries exactly **one status** (`{{STATUS_LABELS}}`), **one priority**
  (`{{PRIORITY_LABELS}}`) and **an area** (`{{AREA_SCHEME}}`). Board **{{BOARD_NAME}}**: one column per status.
- Status labels are **not exclusive** on this GitLab: change a status with
  `scripts/factory/issue-status.sh <n> <status> "<note>"` (removes the old one, posts the note), or
  `glab issue update <n> -l <new> -u <old>`. Never `-l` alone.
- Every status change gets a one-line note starting `Status:`. `blocked` names the obstacle, who can
  clear it, and what "cleared" looks like.
- **Handoff between sessions lives on an issue labelled `{{HANDOFF_LABEL}}`**, one per stream of work;
  the last note is the current state (`scripts/factory/handoff.sh`). Read it at the start; write one
  before you end.
- `scripts/factory/audit-issues.sh` prints nothing when the tracker is healthy. Run it at session
  start and before reporting progress.

## Rules

- **Never state a number you did not measure on this commit.** Run the command, or write `[?]`.
- **Before trusting a check, prove it can fail.** Plant the error; require a failure and an output
  only a real detection prints.
- **Baselines only go down**, in the same MR as the cleanup. Raising one needs a reason in the MR.
- **Clean up what you create**: scratch files (logs, `mktemp` dirs, `.orig`/`.bak`/`.swp`), and any Docker container, volume or image you built; only your own, and say in the report what you removed and what remains. Evidence of a test round is not scratch (it lives outside `/tmp`).
- **A worktree is scratch: remove it once its branch is pushed and the MR is open**, as the last step before you report (`scripts/factory/worktrees.sh --remove <path>`; never `git worktree remove --force`). The script refuses a dirty tree or commits on no remote: then you are not done. To amend later, re-create it from the branch. Create only what you will use, remove only your own.
- **Leave the repository clean**: your branch is deleted when its MR merges (`--remove-source-branch`), no branch holds commits
  without an MR, and `scripts/factory/branches.sh` prints nothing. Run it at the start and before you report; `--delete` removes
  only branches that finished a merged MR.
- **A branch with commits and no MR is lost work**; a "done" with no merged MR is not done.
- **After a squash merge, check the content landed** (`scripts/factory/check-landed.sh`), and run
  the tests on the target's tip.
- **Before an action that is hard to undo** (new remote, force-push, deleting someone else's branch or data, a
  write on production or a real shared environment, merging an MR you did not coordinate): ask, unless the brief says
  `AUTHORISED`. Everything else (reads, your own branch and draft MR, docs, cleanup of your own files) you do
  without asking; never end a report with "do you want me to...?".
- **A tester tests everything the brief's `SCOPE` allows, for real.** Do not invent limits the owner did
  not state ("read-only", "no side effects", "at most one"); list side effects in the report.
  `NOT-TESTABLE` needs an observed fact, never a caution.
- **Credentials:** never try another account, never print or commit a secret. {{ACCOUNT_RULES}}
- {{PROJECT_RULES: styling, env vars, data handling; one line each}}

## Sub-agents and cost

- Brief from `ROLES.md` → _Brief template_: measurements, not conclusions; `AUTHORISED`; done as a
  number; out of scope; "tell me what you did not cover".
- Parallel agents only when their files do not overlap. Shared rules block first in every brief of a
  batch, identical to the byte; start one, let it answer, then the rest.
- Resume a sub-agent by its session id rather than starting a new one; do not poll; do the cheap
  deterministic work (gates, merges, labels) yourself.
- Every sub-agent runs on Gemini 4 Hydrogen (`antigravity/gemini-4-hydrogen-low`), not Neon, whatever model the coordinator runs on (owner decision 2026-12-03);
  do not set a model per task. Never take a sub-agent's report as evidence: re-run its check.
- One unit of work per sub-agent (one module, one MR); it reports and stops. Compact your own session only
  at a natural stop, after the handoff note, then run the resume steps (`method/08`).
- Use the dedicated tools for files (`read`, `grep`, `edit`, `write`) and the shell for git, glab and
  the gates; it is easier to review and to permit.

## Tone of reports

Concise, in English. What was done, how it was checked, what was **not** covered; open questions last.
