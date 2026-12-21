# zpack-factory

Skills and templates that let an LLM agent pick up work in a repository **without the previous conversation**. For GitLab and GitHub.

Chat context gets compacted, sessions end, two agents touch the same repo, a sub-agent starts with nothing. Whatever lived only in the chat is lost. This kit moves the state into the tracker: one status label per issue, a `Status:` note on every change, a `handoff` issue per stream of work, and briefs that carry measurements instead of conclusions.

## Quick start

One command, run inside your repository (needs Node 18+):

```bash
npx zpack-factory setup
```

It detects GitHub or GitLab from the `origin` remote, writes the files the repository needs (`AGENTS.md`, `CLAUDE.md`, `FIVE-MINUTES.md`, ... , `.factory.env`, issue and PR templates, `scripts/factory/`) with what it can measure already filled in (repository, base branch, test and build commands, CI), and installs the 10 skills into `~/.claude/skills`. Restart Claude Code and start a session:

```text
Use factory-onboard. Fill the remaining {{PLACEHOLDERS}} from measurements of this repository. Mark anything you could not measure with [?].
Use factory-resume. Rebuild the real state from the tracker and the repo, report it, change nothing.
```

Safe to re-run. It never overwrites a repository file (a differing one gets a `.factory` copy beside it), never commits, and asks before replacing a skill of the same name that you installed yourself (the old one is moved to a backup folder).

| Option | Effect |
| --- | --- |
| `--labels` | also create the status, priority and handoff labels on the host (needs `gh` or `glab`, logged in) |
| `--yes` | replace same-name skills without asking (they are backed up) |
| `--no-skills` | only write the repository files |
| `--github` / `--gitlab` | override the detected host |
| `--target DIR` | install skills somewhere else, e.g. `~/.config/opencode/skills` for OpenCode |

Other ways to install: Claude Code plugin (`/plugin marketplace add Kenroly05/zpack-factory`, then `/plugin install zpack-factory-github@zpack` or `zpack-factory@zpack`), or a clone with `./install.sh [--github]`.

Requirements: `jq`, and `gh` 2.48+ (GitHub) or `glab` (GitLab).

## Skills

| Skill | Use it |
| --- | --- |
| `factory-resume` | first action of a session and after a compaction: rebuild the real state |
| `factory-coordinate` | run the loop: issue, brief, check the report, merge pinned to the SHA, close |
| `factory-brief` | write a brief a sub-agent can act on with no other context |
| `factory-issue` | create an issue or change its status |
| `factory-verify` | before trusting a check, a number or "it merged": prove the check can fail |
| `factory-review` | read-only second opinion on a PR/MR |
| `factory-architect` | read-only review of structure and reuse |
| `factory-design-review` | UX/UI spec before code, review against it after |
| `factory-onboard` | bring an existing repository into the method with one docs PR |
| `factory-handoff` | last action of a session: what is done, in flight, next, blocked, not covered |

## How it works

```text
owner goal -> coordinator writes the issue -> briefs an implementer
  -> implementer: own worktree, one branch, one PR, gates, report incl. NOT COVERED
  -> coordinator checks the report against commands
  -> independent read-only review when a gate or auth layer changed
  -> merge pinned to the full SHA on green checks
  -> confirm the content landed, close the issue, write a handoff
```

The rule under the others: **proving an adjacent thing is not proving the thing.** A green typecheck proves imports resolve, not that the page renders. A merged PR proves a merge, not that its content is on the branch.

The method is written up in [`coke/method/`](coke/method/) (start with `00-overview.md`; `10-pitfalls.md` lists the incident behind each rule). It uses GitLab wording; [`github/docs/gitlab-vs-github.md`](github/docs/gitlab-vs-github.md) maps it to GitHub.

## Layout

```text
.
├── coke/        GitLab flavour: skills, scripts, templates, agents, briefs, method, CI examples
├── github/      GitHub flavour: skills, scripts, templates, briefs
├── PROMPTS.md   prompts for each stage of a session
├── install.sh   link or copy the skills
└── LICENSE
```

## Limits

- The GitHub scripts are tested against a stub `gh` and read-only calls on a real repo. Write calls on real GitHub are not tested yet.
- Some skills mention `ak-*` (AgentKit) and `<go-guidelines-skill>` / `<ui-guidelines-skill>`. These are optional hooks; write your own or ignore them.
- Model names in `coke/agents/` and `GLOBAL-AGENTS.md` are the author's setup. Change them in each file.

## License

[MIT](LICENSE)
