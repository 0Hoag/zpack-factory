# Onboarding a repository

How the kit was applied to six repositories on 28 and 29 Oct 2026 (two front-ends and four Go back-ends). Repositories differ a lot: one had a
999-line `CLAUDE.md`, one had boilerplate describing another project, one kept live state in a file,
one was already mature. **Apply the principles, not another repository's text.**

## 1. Survey (read-only, about ten minutes)

```bash
cd <repo>
git remote -v; git branch --show-current; git status --short | wc -l; git worktree list
git symbolic-ref refs/remotes/origin/HEAD          # the default branch
ls -a | grep -iE '^(AGENTS|CLAUDE|FIVE|ROLES|ROADMAP|STATUS|README|\.claude|\.gitlab-ci|Makefile|package.json|go.mod)'
wc -l AGENTS.md CLAUDE.md FIVE-MINUTES.md 2>/dev/null
P=$(printf %s '<group/project>' | sed 's#/#%2F#g')
glab api "projects/$P" | jq '{id, default_branch, merge_method, squash_option, only_allow_merge_if_pipeline_succeeds, remove_source_branch_after_merge}'
glab api "projects/$P/labels?per_page=100" | jq -r '[.[].name]|join(", ")'
glab api "projects/$P/boards" | jq -r '.[]|"\(.name): \(.lists|map(.label.name)|join(" / "))"'
grep -n -iE 'auto_merge|when: manual|allow_failure' .gitlab-ci.yml
```

Write down: project id, default and working base branch, merge method, whether CI auto-merges green
MRs (then setup MRs must be drafts), existing labels and boards, existing agent docs and their size
and language, uncommitted work in the shared checkout, other remotes that must never be pushed to.

## 2. Decide per repository

| Found | Do |
| --- | --- |
| no agent docs | create from `templates/`, filled from measurements |
| a huge `CLAUDE.md` / `AGENTS.md` | move the content verbatim to `docs/agents/reference.md` (prove with `diff` that nothing was lost), keep the rules in `AGENTS.md`, make `CLAUDE.md` a pointer |
| boilerplate describing another project | replace it; keep the old text in `docs/agents/<name>-legacy.md` |
| live state kept in a file (a queue with statuses) | keep the order and the reasons in the file; move per-item status onto issues |
| an existing label vocabulary | keep it; add only what is missing (a blocked status, `handoff`); write the mapping into `.factory.env` |
| mature docs | add only the missing pieces (resume, tracking, handoff, sub-agent rules) |
| `remove_source_branch_after_merge` is false | tell the owner to turn it on (a project setting, not yours to change); until then merge with `--remove-source-branch` |
| another remote pointing at a production mirror | write it into `AGENTS.md` as "never push", and push only to `origin` |

## 3. Write, in a worktree

```bash
git -C <repo> fetch origin
git -C <repo> worktree add ../<repo>-wt/docs-agent-setup -b docs/agent-setup origin/<base>
<factory>/scripts/apply.sh ../<repo>-wt/docs-agent-setup --with-scripts
```

Fill every placeholder from measurements: the gates from the Makefile and the CI file (run each
once; mark `[?]` with the reason when it needs a database or network), the incidents from git log,
existing plans and findings. Never invent an incident.

## 4. Set up GitLab

```bash
cd <worktree>                                   # apply.sh wrote .factory.env: edit it first
scripts/factory/bootstrap-gitlab.sh             # dry run
scripts/factory/bootstrap-gitlab.sh --apply
```

Additive only: never rename or delete a label, never relabel existing issues in the setup MR
(relabelling is a separate, owner-approved step). Create one `handoff` issue for the setup stream
with a first note.

## 5. Measure what you wrote

- every command in Resume, Commands and Gates ran once;
- `scripts/factory/audit-issues.sh` runs (it will list existing issues without status: report the count, do
  not fix it in the setup MR);
- `scripts/factory/branches.sh` runs (it reports stale branches and branches without an MR: report them, and delete nothing in the setup MR; list the long-lived ones in `KEEP_BRANCHES`);
- status labels are not exclusive: confirm on your own handoff issue and revert;
- `grep -rn '{{' AGENTS.md CLAUDE.md FIVE-MINUTES.md ROLES.md ROADMAP.md STATUS.md` prints nothing;
- the language check prints only lines kept on purpose.

## Gates in CI

If the repository has no CI, or its CI runs no typecheck, lint or tests, start from `ci-examples/` (`go-backend.gitlab-ci.yml`,
`pnpm-frontend.gitlab-ci.yml`; patterned on project-b controlplane, project A controlplane, project-b and project-a, read not run). They are examples, not templates: `apply.sh`
does not copy them. Adding a gate is its own MR, not part of the docs setup MR, and each gate needs a plant control (`method/07`).

## 6. One MR, merged by its coordinator after verifying it

Docs only, into the base branch, describing what changed, what was measured and what was not
covered. Draft when CI auto-merges. Whoever coordinates the work (`method/01` §13) merges it after verifying it: pipeline green on the exact SHA, content as described. Remove the setup worktree once the MR is open
(`scripts/factory/worktrees.sh --remove <worktree>`).

## What the six onboardings found (so you look for it)

- base branches already red for reasons nobody had noticed (a test rewritten against a removed
  function, a test not updated after a message change, lint failing on `main`);
- secrets in tests or history, and test targets that connect to real databases;
- gates that check nothing (a lint script that finds no files in CI);
- a shared checkout several commits behind its remote, holding uncommitted work;
- a global `glab` call without the project prefix hitting the whole instance: always set the project.
