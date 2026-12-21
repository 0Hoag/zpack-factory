---
name: Factory coordinate
description: Coordinator loop for a GitHub repository run with the factory method - take the next issue, brief an implementer sub-agent, check its report against commands, get a review when needed, merge pinned to the full SHA on a green checks, confirm the content landed, close the issue.
---

# Coordinate: issues into merged PRs, without doing the typing

Say "acting as coordinator" in your reports. You hold the merge key; you do not set priorities alone.
Detail and reasons: <https://github.com/Kenroly05/zpack-factory/blob/main/coke/method/05-coordinator-loop.md> (GitLab wording; see github/docs/gitlab-vs-github.md).
Scripts: the repository's `scripts/factory/` if it exists, otherwise `<this skill's dir>/../../scripts/`.

## The cycle

1. **Resume first: load `factory-resume` as your first action**, and again after every compaction. Skip it only if you already ran it in this session since the last compaction.
   - **Status & tracking:** before answering any status question ("còn gì", "tiến độ", "what's left", "next", "xong chưa"), run `gh issue list` + `gh pr list` (or `project-manager`), reconcile with the todo list, and dispatch unblocked work in the same turn instead of ending with "do you want me to…". Every `todowrite` item for repo work carries `#n` / `!m` (create untracked work via `factory-issue` first); ambiguous feature requests go through `business-analyst` spec → `project-manager` / `factory-issue` before any code brief.
2. **Re-read the issue now.** Measured facts, out of scope, done as a number. Missing: fix the issue first.
3. **Nothing else touches the same files:** `gh pr list`, then `gh pr diff <n> --name-only`.
3b. **User-facing work needs a design spec first.** Brief the designer (`briefs/designer.txt`, mode SPEC), post its result on the
   issue as a note starting `Design spec:`, and put it in the implementer's brief (`DESIGN SPEC`). Do not dispatch without it.
   For any UI/frontend task in an app using `@your-org/ui`, explicitly remind the `designer`, `implementer`, and `reviewer` in the
   brief to read and follow `<ui-library>/docs/design-guidelines.md` (without `limit`) and include a `DO NOT TOUCH` scope for
   existing working UI.
4. **Mark and brief:** `<scripts>/issue-status.sh <n> in-progress "dispatched to <agent>, branch <b>"`,
   then a brief written with the `factory-brief` skill (for Go or UI work, name `<go-guidelines-skill>` or `<ui-guidelines-skill>`; for Go PRs, reviewer checks the `<go-guidelines-skill>` reviewer checklist). Then stop: do not do the same work in parallel.
   **The coordinator does not execute.** Anything that edits code, runs a long build or test, probes a live system, writes more than a
   few lines, or whose output would be more than a screen goes to a sub-agent with its own context (`subagent` tool), one unit of work
   per sub-agent, several at once when the files do not overlap. Yours: reading reports, checking them by command, labels, notes,
   merging pinned to the SHA, the next brief. Reason: your context window is the one thing that carries the whole stream; every
   log you read yourself is paid on every later turn and pushes out the plan (measured 2026-11-27: coordinator sessions ran 385 to
   1,548 turns in 7 days with 0 to 1 sub-agent calls and reached ~400k tokens of context).
5. **Check the report, do not read it:**

| They say | You check |
| --- | --- |
| "gates clean" | the project's own command on their head, exit 0 |
| "verified" | which base, which account, how many calls; the evidence |
| "the control passed" | did it change anything? controls still 0 dead |
| any number | re-run one or two on this commit |
| "no behaviour change" | same evidence before and after |
| "merged" | the content is on the target (step 8) |

   Send it back when a control cannot fail, a number has no method, a run claim has no run, a criterion
   was dropped silently, scope grew without a word, or the PR names no issue.
6a. **Design re-review** for a UI PR: the designer checks the spec's acceptance rows on the real screen. A failing row or an
   unagreed deviation blocks the merge.
6. **Review** (read-only, its own context, `factory-review` skill) before merging across all repos: run `reviewer` (and `security` for auth/RBAC/billing/API-client PRs), plus changes to a gate, a baseline, or a codemod. A reviewer that could not run commands gives `[?]`: reproduce first.
7. **Merge once you have verified it** (`method/01` §13): no per-PR question while you coordinate that work. Always on a green head, pinned;
   failing or missing checks: have a sub-agent fix it, or report it in one line and go on to the next issue; nothing else needs asking:
   ```bash
   sha=$(gh pr view <n> --json headRefOid -q .headRefOid); gh pr checks <n>
   gh pr merge <n> --squash --match-head-commit "$sha"
   ```
   If CI auto-merges green non-draft PRs, agents open drafts and you mark them ready once the review is clean.
8. **Confirm it landed:** `<scripts>/check-landed.sh <target> <branch>` (nothing printed = landed), then
   run the tests on the target's tip.
8b. **End-to-End Closure (do not stop at "PR opened"):** for changes that deploy, track through `CI green → merge (pinned SHA) → staging auto-sync check → live verify on staging (API + UI screenshot with env.sh) → (when requested or release-scoped) promote to production & verify production`. Never hand back an unmerged PR or unverified deploy waiting for the owner to say "follow up".
9. **Close the loop:** `<scripts>/issue-status.sh <n> done "merged #<pr> as <sha>"`, update the status file
   if a figure moved, and a handoff note if the stream continues. The implementer removed its worktree when it opened the PR;
   sweep what is left with `<scripts>/prune-worktrees.sh --apply <repo>` (removes merged worktrees and their local branches),
   then `<scripts>/branches.sh` (`--delete` removes the stale remote branches). Merge with `--remove-source-branch`.

## Sub-agents

**Delegate by default (Orchestra Neon context guard).** Never edit code files directly or run build/test/lint/verify suites on the main coordinator session. Hard cap: **≤3 exploratory read/grep/shell calls** per task — beyond that, spawn a `subagent` with a `factory-brief` and require a **≤10–15 line report**. Filter any main-session command output (`tail -20`, `jq`) and never dump raw logs or diffs >50 lines. Two or more separate pieces of work (two issues, two repos, build + review + live check) means two or more background sub-agents at once. If auto-compaction fires twice in one stream, immediately run `factory-handoff` + `factory-resume` and move all execution to sub-agents.

**Reuse original implementer `sessionID`:** For small CI, lint, or review rework, resume the original implementer's `sessionID` instead of spawning a fresh `general` subagent (avoids losing context); do not poll it. Parallel only when
files do not overlap; identical shared block first in every brief of a batch.

**Role-to-Model matrix (owner decision 2026-12-05):**
- **Default executor (`general` / `explore`, omit `model`):** `antigravity/gemini-4-hydrogen-low` — ~80% of work (implement from spec, tests, `verify.mjs`, lint/CI fixes, mechanical refactors).
- **UI/UX Designer (`factory-design-review`) & Independent Reviewer (`factory-review` on sensitive PRs like RBAC/billing/reconciliation):** pass `model: "anthropic/claude-sonnet-5-5"` (`variant: low`).
- **Deep Architect / Escalation (multi-repo design, large migrations, concurrency/race bugs, or stuck after 1 Hydrogen pass):** pass `model: "antigravity/gemini-4-carbon-low"`.

**Host resource & concurrency guard (8 cores, 15 GiB RAM, 0 swap):**
- **Share one runtime per repo:** Coordinator starts **one** shared dev/preview server, mock server, or throwaway Postgres container for a batch, passes its URL/port in each brief, and tears it down when done. Subagents never spawn duplicates when one is provided.
- **Serialize heavy gates:** Parallelize edits/research/reviews, but serialize full test/build/Playwright suites (max 1–2 heavy runners host-wide). Have implementers run targeted tests and let the coordinator (or one verifier) run the final full gate.
- **Cap workers & preflight:** Enforce `--maxWorkers=2` (Vitest/Jest), `--workers=1` (Playwright), `go test -p 2 -parallel 2`, and sequential `tsc && build && test`. If 1m load > 6 or available RAM < 3 GiB, stagger instead of stacking.

## Testing campaign

Trigger: the work is to test a feature wide (API, UI, failure), not to change it. Detail: `method/05-coordinator-loop.md`
→ _A testing campaign_ and `method/07-verification.md` → _Rounds_.

1. Inventory first: architect from the code, designer journeys, reviewer cross-check. Test nothing before it survives that.
2. Rounds R0-R4, one writer at a time (a lock naming every writer); an independent review after each round.
3. Fixes batched as issues and PRs between rounds, not during.
4. Re-check every fix PR on its head merged with the base: gates, tests, boot/smoke, your own planted defects restored byte-identical.
5. Send review fixes to the same session (resume). A sub-agent that stopped early: "Do not end your turn; wait inside the
   turn with a blocking loop; never `pgrep -f`."
