# zpack-factory, GitHub flavour

The same ten skills as the GitLab kit, built on `gh`, issues, labels and pull requests.

Differences from the GitLab flavour: [`docs/gitlab-vs-github.md`](docs/gitlab-vs-github.md).
Project overview and the method: [top-level README](../README.md).

## Install

```text
/plugin marketplace add Kenroly05/zpack-factory
/plugin install zpack-factory-github@zpack
```

Or from a clone: `./install.sh --github` (add `--target ~/.config/opencode/skills` for OpenCode). Install one flavour, not both: the skill names are the same.

## Use it on a repository

Needs `gh` (2.48+), `jq`, and `gh auth login`.

```bash
git -C <repo> worktree add ../repo-factory -b chore/factory-setup origin/main
<this dir>/scripts/apply.sh ../repo-factory --with-scripts
# edit ../repo-factory/.factory.env (GITHUB_REPO, labels), fill the {{PLACEHOLDERS}}
cd ../repo-factory && scripts/factory/bootstrap-github.sh --apply    # creates the labels
```

Open one PR with the docs and do not merge your own setup PR. Then start sessions with the prompts in [`PROMPTS.md`](../PROMPTS.md).

## Contents

| Path | What |
| --- | --- |
| `skills/` | the ten skills |
| `scripts/` | `issue-status.sh`, `handoff.sh`, `audit-issues.sh`, `bootstrap-github.sh`, `apply.sh`, `check-landed.sh`, `worktrees.sh` |
| `templates/` | `AGENTS.md`, `ROLES.md`, `STATUS.md`, ..., `.github/ISSUE_TEMPLATE/`, `.github/PULL_REQUEST_TEMPLATE.md` |
| `briefs/` | brief templates for sub-agents |
| `factory.env.example` | per-repository settings |
