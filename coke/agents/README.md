# Factory agents

Pre-configured OpenCode agents that pair the `@factory` method with role-appropriate models and permissions.

| Name | Mode | Default `model` | Access | Purpose |
| --- | --- | --- | --- | --- |
| `architect` | `subagent` | `antigravity/gemini-4-carbon-low` | read-only | Multi-repo design, migrations, concurrency, and layer boundaries (`factory-architect`) |
| `business-analyst` | `subagent` | `anthropic/claude-opus-5-5` (`variant: low`) | read-only | Turn ambiguous requests into testable Business Specs & Acceptance Criteria |
| `designer` | `subagent` | `anthropic/claude-sonnet-5-5` (`variant: low`) | read-only | Pre-code UX/UI specs and post-code UI/UX reviews (`factory-design-review`) |
| `reviewer` | `subagent` | `anthropic/claude-sonnet-5-5` (`variant: low`) | read-only | Evidence-first MR review for diffs, RBAC, billing, and false passes (`factory-review`) |
| `security` | `subagent` | `anthropic/claude-sonnet-5-5` (`variant: low`) | read-only | Security review for MR diffs, auth/RBAC, secrets, injection, billing, and supply-chain risks |
| `verifier` | `subagent` | `antigravity/gemini-4-hydrogen-low` | read+write | Evidence-first verification for builds, tests, Playwright UI checks, and staging (`factory-verify`) |

## Install for OpenCode

Link each agent file into `~/.config/opencode/agents/` so existing agents in the target are left alone and `git pull` updates them on macOS and Linux:

```bash
F=$ZPACK_FACTORY/coke   # path of your clone
mkdir -p ~/.config/opencode/agents
for a in "$F"/agents/*.md; do
  [ "$(basename "$a")" = "README.md" ] && continue
  ln -sfn "$a" ~/.config/opencode/agents/"$(basename "$a")"
done
```

Verify that OpenCode loads all 6 agents:

```bash
opencode debug agents
```

## Model overrides

Each agent pins a `model:` (and optional `variant:`) in its YAML frontmatter (e.g. `anthropic/claude-sonnet-5-5` with `variant: low`). Claude models use the `anthropic` provider (not `antigravity/claude-*`) to avoid Antigravity quota limits. If your OpenCode provider uses different model IDs, override `agent.<name>.model` in `~/.config/opencode/opencode.json` (or `.opencode/opencode.json` per repository) without editing the symlinked files.
