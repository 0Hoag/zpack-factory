# GitLab flavour vs GitHub flavour

The skills keep the same names and the same method. Only the tracker commands and a few words change.
The method documents live once, under [`coke/method/`](../../coke/method/), and use GitLab wording. Read them with this table.

| In the method documents | In the GitHub flavour |
| --- | --- |
| merge request, MR, `!40` | pull request, PR, `#40` |
| `glab` | `gh` |
| `GITLAB_PROJECT` | `GITHUB_REPO` (`owner/name`) |
| scoped label `status::review` | plain label `status:review` |
| board built from labels | not created by a script: use a GitHub Project in the web UI, or `gh issue list --label "status:review"` |
| issue notes (`Status:` note) | issue comments (`Status:` comment) |
| `glab ci status`, pipeline | `gh run list`, `gh pr checks`, "checks" |
| `glab mr merge --sha <sha>` | `gh pr merge <n> --squash --match-head-commit <sha>` |
| `.gitlab/issue_templates`, `.gitlab/merge_request_templates` | `.github/ISSUE_TEMPLATE`, `.github/PULL_REQUEST_TEMPLATE.md` |
| `.gitlab-ci.yml` | `.github/workflows/*.yml` |
| `bootstrap-gitlab.sh` | `bootstrap-github.sh` (labels only) |

What does not change: one status label per open issue, a `Status:` note on every change, the `handoff` issue, briefs with measurements, `Closes #n` in the PR description, merge pinned to the full head SHA, and `check-landed.sh` after a squash merge.

## Scripts

Ported to `gh`: `lib.sh`, `issue-status.sh`, `handoff.sh`, `audit-issues.sh`, `bootstrap-github.sh`, `apply.sh`.
Unchanged (plain git): `check-landed.sh`, `worktrees.sh`.

Not ported yet: `branches.sh`, `prune-worktrees.sh`, `sessions.sh`, `audit-compaction.sh`, `hourly-check.sh`, and the CI examples. The first two need the GitHub equivalent of "branch with no open PR"; the rest are OpenCode or host tooling.

## GitHub specifics worth knowing

- The issues API also returns pull requests. The scripts filter them out.
- Labels are never exclusive on GitHub, so `issue-status.sh` removes the old status label itself.
- `gh api --paginate --slurp` needs `gh` 2.48 or newer.
- `Closes #n` only closes the issue when the PR targets the default branch, as on GitLab.
- Branch protection and required checks decide whether a pinned merge is possible; the skills assume the checks on the head commit are green before merging.

## How it was tested

The scripts ran against a stub `gh` with fixture data (audit findings, status changes including close and reopen, handoff validation, label bootstrap, template apply). Read-only calls also ran against a real repository. Write calls against real GitHub, and a full session driven by the skills, have not been tested.
