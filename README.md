# zpack-factory

Skills and templates for running a GitLab repository with LLM agents, so a new session can pick the work up without the previous conversation.

An agent's context gets compacted, its session ends, two sessions touch the same repo, a sub-agent starts with nothing. Each of those loses state that lived only in the chat. This kit puts the state where any session can read it: GitLab issues with one status label each, a board, a `Status:` note on every change, and a `handoff` issue per stream of work.

It was extracted from two production repositories and corrected through real incidents. Every rule in [`coke/method/10-pitfalls.md`](coke/method/10-pitfalls.md) has the incident that produced it.

## What you get

**10 skills** (Claude Code and OpenCode `SKILL.md` format):

| Skill | When to use it |
| --- | --- |
| `factory-resume` | First action of a session, and again after a context compaction. Rebuilds the real state from GitLab and the repo. |
| `factory-coordinate` | Run the coordinator loop: take an issue, brief an implementer, check the report, merge, close. |
| `factory-brief` | Write a brief a sub-agent can act on with no other context. |
| `factory-issue` | Create an issue or change its status (todo, in progress, review, blocked, done). |
| `factory-verify` | Before trusting a check, a number or "it merged": prove the check can fail. |
| `factory-review` | Read-only second opinion on an MR: false passes, controls that cannot fail, claims that do not reproduce. |
| `factory-architect` | Read-only review of structure and reuse: one purpose handled in two places, code in the wrong layer. |
| `factory-design-review` | UX/UI spec before code, review against it after. |
| `factory-onboard` | Bring an existing repository into the method with one docs MR. |
| `factory-handoff` | Last action of a session: write what is done, in flight, next, blocked and not covered. |

**Also in the repo:** 11 method documents, templates (`AGENTS.md`, `ROLES.md`, `STATUS.md`, issue and MR templates), 6 agent role definitions, brief templates, bash scripts for the GitLab side, and CI examples.

## Requirements

- A GitLab repository. The scripts use [`glab`](https://gitlab.com/gitlab-org/cli) and `jq`.
- Claude Code or OpenCode for the skills.
- `sessions.sh` and `audit-compaction.sh` need OpenCode; nothing else does.

## Install

**As a Claude Code plugin**

```text
/plugin marketplace add Kenroly05/zpack-factory
/plugin install zpack-factory@zpack
```

**With the install script** (Claude Code, OpenCode, or any tool that reads `SKILL.md`)

```bash
git clone https://github.com/Kenroly05/zpack-factory.git
cd zpack-factory
./install.sh                                          # links into ~/.claude/skills
./install.sh --target ~/.config/opencode/skills       # OpenCode
./install.sh --copy                                   # copy instead of link
```

Linked installs update with `git pull`. The skills call scripts from this repo; either set `ZPACK_FACTORY` to the clone path, or copy the scripts into the target repository (next section).

## Use it on a repository

1. Create a worktree of your repository off its base branch.
2. `coke/scripts/apply.sh <worktree> --with-scripts` copies the templates, `.factory.env` and the scripts. It never overwrites a file; a clash gets a `<file>.factory` beside it to merge by hand.
3. Edit `.factory.env` (project, base branch, labels) and fill the `{{PLACEHOLDERS}}` from measurements.
4. `scripts/factory/bootstrap-gitlab.sh` shows the labels and board lists it would create; add `--apply` to create them.
5. Open one MR with the docs. Do not merge your own setup MR.

Or give an agent [`coke/briefs/onboard-repo.txt`](coke/briefs/onboard-repo.txt) and let `factory-onboard` do it.

From then on, [`PROMPTS.md`](PROMPTS.md) has a prompt for each stage of a session: resume, hand off work, fix a bug, review, end the session.

## The loop

```text
owner goal
  -> coordinator measures and writes the issue
  -> coordinator briefs an implementer
  -> implementer: own worktree, one branch, one MR, gates, report (including NOT COVERED)
  -> coordinator checks the report against commands
  -> independent read-only review when a gate or auth layer changed
  -> merge pinned to the full SHA on a green pipeline
  -> confirm the content landed, close the issue, write a handoff
```

The rule under the others: **proving an adjacent thing is not proving the thing.** A green typecheck proves imports resolve, not that the page renders. A merged MR proves a merge, not that its content is on the branch.

## Layout

```text
.
├── PROMPTS.md          prompts for each stage of a session
├── install.sh          links or copies the skills
├── .claude-plugin/     marketplace manifest
└── coke/               the kit
    ├── method/         the method, documents 00-10
    ├── skills/         the 10 skills
    ├── agents/         role definitions: architect, business-analyst, designer, reviewer, security, verifier
    ├── briefs/         brief templates for sub-agents
    ├── templates/      files a target repository gets
    ├── scripts/        bash tooling for issues, handoffs, worktrees, audits
    └── ci-examples/    example GitLab pipelines
```

Reading order for the method: `00` overview, `01` principles, `02` documents, `04` issues, `05` coordinator loop, `06` briefs, `07` verification, `08` resume and handoff, `03` roles, `09` onboarding, `10` pitfalls.

## Notes

- Some skills mention `ak-*` skills (AgentKit) and `<go-guidelines-skill>` / `<ui-guidelines-skill>`. These are optional. Install AgentKit separately if you want it, and write your own language or UI guideline skill under those names, or ignore the lines.
- Model names in the agent definitions and `GLOBAL-AGENTS.md` are the author's own setup. Change them in each agent's frontmatter.
- The method is built around GitLab. A GitHub port would need the scripts and the label/board model rewritten.
