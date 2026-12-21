# Skills

Ten agent skills in the `SKILL.md` format used by Claude Code and OpenCode. The model sees only each skill's name and description; the body loads when the task needs it.

| Skill | Use it |
| --- | --- |
| `factory-resume` | at the start of a session and after a context compaction |
| `factory-issue` | to create an issue, change its status, mark it blocked |
| `factory-handoff` | before a session ends or hands work over |
| `factory-coordinate` | to run the coordinator loop: dispatch, check a report, merge, close; also a testing campaign |
| `factory-brief` | to write a brief for a sub-agent |
| `factory-verify` | before trusting a check, a number, or "it merged" |
| `factory-review` | for a read-only review of an MR or of a verification report |
| `factory-architect` | for a read-only code-quality and reuse review of an MR |
| `factory-design-review` | for a read-only UX/UI review of a front-end MR or screen |
| `factory-onboard` | to bring a repository into the method |

Some skills mention `<go-guidelines-skill>`, `<ui-guidelines-skill>` and the `ak-*` skills (AgentKit). They are optional hooks: write your own language or UI guideline skill under that name, or ignore the line.

## Install

From the repository root, `./install.sh` links these skills into `~/.claude/skills` (`--target DIR` for another location, `--copy` to copy instead of link). See the top-level README for the plugin install.

## Where the scripts are

Skills call the factory scripts. They use the repository's copy when it has one (`scripts/factory/`, put there by `scripts/apply.sh --with-scripts`), otherwise the kit's `<skill base dir>/../../scripts/`. Both read `.factory.env` from the repository root.

## Global rules on another machine

`templates/GLOBAL-AGENTS.md` holds the shared rules. Install its first line and its `## Autonomy` section onward as your agent's global instructions file (for OpenCode `~/.config/opencode/AGENTS.md`, for Claude Code `~/.claude/CLAUDE.md`), and add your machine's own sections after it. Back up an existing file first.
