# zpack-factory

Skills and templates that let an LLM agent pick up work in a repository **without the previous conversation**. For GitLab and GitHub.

Chat context gets compacted, sessions end, two agents touch the same repo, a sub-agent starts with nothing. Whatever lived only in the chat is lost. This kit moves the state into the tracker: one status label per issue, a `Status:` note on every change, a `handoff` issue per stream of work, and briefs that carry measurements instead of conclusions.

## Quick start

Pick the flavour that matches your host.

| | GitLab | GitHub |
| --- | --- | --- |
| Folder | [`coke/`](coke/) | [`github/`](github/) |
| CLI | `glab`, `jq` | `gh` 2.48+, `jq` |
| Plugin | `/plugin install zpack-factory@zpack` | `/plugin install zpack-factory-github@zpack` |
| Script | `./install.sh` | `./install.sh --github` |
| npm | `npx zpack-factory install` | `npx zpack-factory install --github` |

**1. Install the skills** (Claude Code plugin shown; OpenCode: `./install.sh --target ~/.config/opencode/skills`)

```text
/plugin marketplace add Kenroly05/zpack-factory
/plugin install zpack-factory-github@zpack
```

Or with npm, no clone needed:

```bash
npx zpack-factory install --github      # skills into ~/.claude/skills (GitLab: drop the flag)
npx zpack-factory init <repo-dir> --github   # step 2 below in one command
```

**2. Set up a repository.** Create a worktree, copy the templates and scripts in, then create the labels:

```bash
<kit>/scripts/apply.sh <worktree> --with-scripts       # <kit> is coke/ or github/
# edit <worktree>/.factory.env, fill the {{PLACEHOLDERS}}
cd <worktree> && scripts/factory/bootstrap-github.sh --apply    # GitLab: bootstrap-gitlab.sh
```

Open one PR/MR with the docs. Do not merge your own setup PR.

**3. Run a session.** Tell the agent which skill to use. The full set is in [`PROMPTS.md`](PROMPTS.md); the core is four:

```text
Use factory-resume. Rebuild the real state from the tracker and the repo, report it, change nothing.
Use factory-coordinate. Goal: <one sentence>. Done when: <a command or number>. Do not stop to ask for a "go".
Use factory-review on PR #<n>. Read-only. Report false passes and claims that do not reproduce.
Use factory-handoff. Write DONE / IN FLIGHT / NEXT / BLOCKED ON / NOT COVERED on the handoff issue.
```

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
