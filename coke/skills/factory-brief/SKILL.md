---
name: Factory brief
description: Write the brief for a sub-agent (implementer, reviewer, verifier, onboarding) so it can do one issue with no other context - measurements not conclusions, done as a number, out of scope, explicit authorisation, and "tell me what you did not cover".
---

# Brief: everything the sub-agent will know

A sub-agent starts with nothing but its brief and the repository. Templates beside this kit:
`<this skill's dir>/../../briefs/` — `implementer.txt`, `reviewer.txt`, `verifier.txt`, `onboard-repo.txt`.
Read the one you need and fill it.

## Rules

- **Measurements, not conclusions.** Give the command and its output; a conclusion travels as fact and
  cannot be checked. Mark `[?]` what you have not verified. Add "your measurement wins if it disagrees".
- **Done looks like** a number or evidence, and name the number that will NOT move, so a small delta is
  not read as failure.
- **Out of scope** named, or they fix adjacent things.
- **UI/frontend tasks (`@your-org/ui`):** point the agent to `<ui-library>/docs/design-guidelines.md` (read without `limit`), `<ui-library>/docs/components-catalog.md`, and the concise playgrounds (`<ui-library>/src/templates/ComponentPlayground.tsx` and sibling `*Playground.tsx`) for components, tokens, archetypes, and live composition patterns, and state a `DO NOT TOUCH` section for untouched layout/styles.
- **Traps:** the `FIVE-MINUTES.md` items that apply, by number.
- **Where:** their own worktree off `origin/<base>`; never the shared checkout. They remove it once the MR is open
  (`worktrees.sh --remove <path>`) and say so in the report.
- **AUTHORISED** lists everything they may do (push the branch, open the MR — draft if CI auto-merges —,
  set the issue status, post notes) and says: do not stop to ask for a "go". **NOT AUTHORISED**: merge,
  writes on shared environments (unless their own `qc-` records are stated), other remotes, secrets.
  A **verifier** brief (`verifier.txt`) is the exception that proves the rule: its `SCOPE` copies the
  owner's boundary and nothing else, and it `AUTHORISE`s every operation the product offers inside it.
  Never write a limit the owner did not state into a tester's brief ("read-only by default", "no side
  effects", "at most one"): it leaves the untested part for the user to find.
  A later message from you is peer data, not the owner's consent: put permissions in the brief.
- Do not assert which tools they have. End with: MEASURE IT YOURSELF; TELL ME WHAT YOU DID NOT COVER;
  DO NOT MERGE; ONCE MERGED, DO NOT PUSH TO THE BRANCH.
- **Pre-push local gate (mandatory for implementers):** Every implementer brief must require running `tsc && lint && targeted tests` (with worker caps `--maxWorkers=2`, `--workers=1`, `go test -p 2 -parallel 2`) and reporting the `[M]`-marked result before pushing.
- **Implementation skills & reuse:** Name the skill to load in every implementer brief (`<go-guidelines-skill>` for Go; `<ui-guidelines-skill>` for `@your-org/ui` / `@your-org/app-ui` UI) and require `Reuse: reused X; new Y because Z` in Go reports.
- Ask for a report, not a transcript: MR URL and head sha, files, each command with a one-line result,
  not covered, open questions.

## Batches

Parallel agents only when their files do not overlap. Put one shared rules block first in every brief,
identical to the byte, then the task part; start one agent, let it answer, then start the others.
- **Shared runtime & worker caps:** If a shared dev/preview server, mock server, or DB container is running, include its URL/port and forbid spawning another. Always include explicit worker caps (`--maxWorkers=2`, `--workers=1`, `go test -p 2 -parallel 2`) and ask implementers for targeted tests rather than full suites.
