---
name: Factory onboard
description: Bring a GitHub repository into the factory method - survey it read-only, then in a worktree add CLAUDE.md, AGENTS.md, FIVE-MINUTES.md, ROLES.md, ROADMAP.md, STATUS.md and .factory.env from measurements, create the status labels and board, open one docs PR and a handoff issue.
---

# Onboard a repository

Full procedure: <https://github.com/Kenroly05/zpack-factory/blob/main/coke/method/09-onboarding-a-repo.md> (GitLab wording; see github/docs/gitlab-vs-github.md) — read it in full first.
Kit root: `<this skill's dir>/../..` (templates, scripts, briefs). Apply the principles, not another
repository's text.

## Steps

1. **Survey, read-only:** remotes (another remote may be a production mirror: never push there), default and
   working branch, merge method, CI auto-merge, existing agent docs (size, language), labels and boards
   (`gh label list`, `gh project list`), uncommitted work in the shared checkout.
2. **Decide per finding** (method 09 table): create, move a huge file verbatim to `docs/agents/` and prove
   with `diff`, replace boilerplate (keep the old text), keep an existing label vocabulary and add only what
   is missing, move live state out of files onto issues.
3. **Worktree:** `git worktree add ../<repo>-wt/docs-agent-setup -b docs/agent-setup origin/<base>`, then
   `<kit>/scripts/apply.sh <worktree> --with-scripts` (never overwrites; existing files get `.factory`).
4. **Fill from measurements:** every `{{...}}` (`grep -rn '{{' <worktree>` ends empty). Gates from the
   Makefile and CI, each run once (`[?]` with the reason if it needs a database or network). Incidents from
   git log and existing plans; never invent one. English for every agent doc.
5. **GitHub:** edit `.factory.env`, then `scripts/factory/bootstrap-github.sh` (dry run), then `--apply`.
   Additive only: never rename or delete a label, never relabel existing issues in the setup.
6. **Measure what you wrote:** the Resume commands run; `audit-issues.sh` runs (report the count of
   unlabelled issues, do not fix them here); status labels are not exclusive (confirm on your handoff issue).
7. **One docs PR** into the base branch (draft if CI auto-merges), describing what changed, what was
   measured, what was not covered. Create a `handoff` issue "Handoff: agent setup and docs" with a first note
   (`factory-handoff` skill). Run `<scripts>/branches.sh` and report what it finds; delete nothing in the setup PR. The coordinator merges the setup PR after verifying it (`method/01` §13). Remove the setup worktree once the PR is open
   (`scripts/factory/worktrees.sh --remove <worktree>`).

Report: PR URL, files with line counts, GitHub objects created, measurements, not covered, owner questions.
