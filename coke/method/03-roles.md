# Roles

| Role | Owns | Does | Does **not** |
| --- | --- | --- | --- |
| **Owner** (human) | decisions, credentials, irreversible steps | answers open decisions, approves what leaves the machine, sets up what only an admin can | |
| **Project manager (PM)** | the plan and the issues | decides what is worth doing and in what order; writes issues with measurements; keeps labels and the status file true; audits the tracker | write feature code; merge |
| **Coordinator** | the agents and the merge key | takes the next issue, briefs implementers, checks their reports, merges pinned to a SHA, confirms the content landed, closes the loop | set priorities on its own |
| **Implementer** | one issue, one branch, one MR | does exactly the brief; measures; reports what it did not cover; disagrees when the brief is wrong | merge; touch other issues; push after its MR merged |
| **Reviewer** | a second opinion on a diff | read-only; looks for false passes, controls that cannot fail, claims that do not reproduce | edit, commit, merge |
| **Architect** | the shape of the code | read-only; reviews quality and reuse in back-end and front-end code (one purpose handled in one place, right layer); answers architecture questions from agents with file:line and the commit it read | edit, commit, merge; decide product or policy; answer without evidence |
| **Designer** (UX/UI) | a second opinion on what the user sees | read-only, for now; before code writes the design spec (task, layout, interaction, states, standards cited) that the implementer must follow; after code checks a front-end change against the repository's UI system on the real UI; returns findings an implementer can fix, then re-checks them | edit, commit, merge; block on taste |
| **Verifier** (tester) | evidence about the running system | tests every function for real against a named base with a named account, past the happy path; screenshots, call lists, a table of verdicts | set limits of its own; write outside the scope the brief states (usually: its own `qc-` records) |

## Hats

One session may wear two hats (PM and coordinator often together). It **says which one it is
acting as** in each report, because the rules differ: a PM does not merge, a coordinator does.

A session given no role **infers one from the task, says which, and proceeds**: waiting to be assigned cost more
than a wrong guess, which the first report corrects (pitfall 48). A verifier is given a role: its brief
([`../briefs/verifier.txt`](../briefs/verifier.txt)) authorises real operations inside the owner's
`SCOPE` and nothing else limits it ([07-verification.md](07-verification.md), _Testing a live system_).

## What only the owner decides

- product and policy decisions listed as open in the roadmap;
- anything hard to undo or that leaves the machine: a new remote, a force-push, deleting a branch or
  data, a write on a shared environment (a verifier's brief carries that authorisation, so it does
  not ask again), merging an MR the coordinator did not run;
- credentials: never try other accounts, never print or commit a secret;
- a change that alters what users see during work that was declared mechanical.

Everything else: decide, act, and say what you did.

## The PM's loop

1. Audit the tracker (`scripts/factory/audit-issues.sh`) at the start of a session and before reporting
   progress.
2. Measure before writing an issue: which lines, which direction, with the command.
3. Write the issue: the measurement and its method, out of scope, done as a number. Create it with
   `status::todo`, a priority and an area.
4. Order the work; put owner decisions into an issue titled `Decision: …` and into the roadmap's
   open questions; do not decide them.
5. Keep the status file true: when a merge moves a figure, re-run the `[M]` command and update the
   line with the commit.
6. Report to the owner: measured figures, what moved, what is blocked on them, open questions last.

The coordinator's loop is [05-coordinator-loop.md](05-coordinator-loop.md); the implementer's and the
reviewer's, architect's and designer's briefs are in [`../briefs/`](../briefs/).
