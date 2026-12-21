#!/usr/bin/env bash
# Lists the git worktrees of one or more repositories and removes those that have converged into the
# base branch. Dry run by default.
#
#   prune-worktrees.sh <repo>...            # report only
#   prune-worktrees.sh --apply <repo>...    # remove converged worktrees and their local branches
#
# A worktree is converged when all three hold:
#   1. it has no uncommitted or untracked changes;
#   2. its branch has no open MR on GitLab (checked with glab when the remote is GitLab);
#   3. its content is on origin/<default branch>: HEAD is an ancestor of it, or (squash merge) every file
#      the branch changed since the merge base is identical on the default branch.
# Anything else is kept and the reason is printed. The main checkout is never touched.
set -uo pipefail
apply=0; [ "${1:-}" = "--apply" ] && { apply=1; shift; }
[ $# -gt 0 ] || { echo "usage: prune-worktrees.sh [--apply] <repo>..." >&2; exit 2; }

for repo in "$@"; do
  repo=$(cd "$repo" && git rev-parse --show-toplevel) || continue
  git -C "$repo" fetch -q --prune origin 2>/dev/null
  proj=$(git -C "$repo" remote get-url origin 2>/dev/null | sed -nE 's#^(git@|https://)[^:/]+[:/](.+)\.git$#\2#p')
  # The remote's default branch, asked live: a local origin/HEAD can be stale.
  base=""
  [ -n "$proj" ] && command -v glab >/dev/null && base=$(glab api "projects/$(printf %s "$proj" | jq -sRr @uri)" 2>/dev/null | jq -r '.default_branch // empty')
  [ -n "$base" ] || base=$(git -C "$repo" ls-remote --symref origin HEAD 2>/dev/null | awk '/^ref:/{sub("refs/heads/","",$2);print $2}')
  [ -n "$base" ] || { echo "== $repo: cannot tell the default branch, skipped"; continue; }
  base="origin/$base"; git -C "$repo" fetch -q origin "${base#origin/}" 2>/dev/null
  echo "== $repo (base $base)"
  git -C "$repo" worktree prune
  git -C "$repo" worktree list --porcelain | awk '/^worktree /{print substr($0,10)}' | tail -n +2 | while read -r wt; do
    branch=$(git -C "$wt" branch --show-current 2>/dev/null); head=$(git -C "$wt" rev-parse HEAD 2>/dev/null)
    label="$wt [${branch:-detached ${head:0:8}}]"
    if [ -n "$(git -C "$wt" status --porcelain 2>/dev/null)" ]; then echo "keep   $label: uncommitted changes"; continue; fi
    if [ -n "$branch" ] && [ -n "$proj" ] && command -v glab >/dev/null; then
      open=$(glab api "projects/$(printf %s "$proj" | jq -sRr @uri)/merge_requests?state=opened&source_branch=$(printf %s "$branch" | jq -sRr @uri)" 2>/dev/null | jq -r '[.[]|"!\(.iid)"]|join(" ")')
      [ -n "$open" ] && { echo "keep   $label: open MR $open"; continue; }
    fi
    why=""
    if git -C "$repo" merge-base --is-ancestor "$head" "$base" 2>/dev/null; then why="HEAD is on $base"
    else
      mb=$(git -C "$repo" merge-base "$head" "$base" 2>/dev/null)
      files=$(git -C "$repo" diff --name-only "$mb" "$head" 2>/dev/null)
      # shellcheck disable=SC2086  # $files is a newline list of paths, split on purpose
      if [ -n "$mb" ] && [ -n "$files" ] && [ -z "$(git -C "$repo" diff --name-only "$head" "$base" -- $files)" ]; then
        why="all $(wc -l <<<"$files" | tr -d ' ') changed files identical on $base (squash-merged)"
      fi
    fi
    if [ -z "$why" ]; then echo "keep   $label: has content not on $base"; continue; fi
    if [ $apply = 1 ]; then
      git -C "$repo" worktree remove "$wt" && echo "REMOVED $label: $why"
      [ -n "$branch" ] && git -C "$repo" branch -D -q "$branch" 2>/dev/null && echo "        deleted local branch $branch"
    else echo "remove $label: $why"; fi
  done
done
