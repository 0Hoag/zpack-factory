#!/usr/bin/env bash
# After a squash merge: did the PR's content reach the target? Compares trees, not commits
# (`git log target..branch` is never empty after a squash and means nothing).
# Scoped to the PR's own files so changes the target gained later do not cry wolf.
#
#   check-landed.sh <target-branch> <mr-branch>      # run inside the repository
# Prints nothing and exits 0 when everything landed. A `+` line in the output is content the
# branch has and the target lacks: that did not land. A `-` line is the target moving on.
set -euo pipefail
target="${1:?usage: check-landed.sh <target-branch> <mr-branch>}"; branch="${2:?usage: check-landed.sh <target-branch> <mr-branch>}"

git fetch -q origin "$target"
if ! git fetch -q origin "$branch" 2>/dev/null; then
  echo "origin/$branch is gone (deleted on merge): nothing can be pending there" >&2; exit 0
fi
files=$(git diff --name-only "origin/$target...origin/$branch")
[ -n "$files" ] || exit 0
# shellcheck disable=SC2086
out=$(git diff "origin/$target" "origin/$branch" -- $files)
[ -z "$out" ] && exit 0
{ echo "$out" | grep -E '^(\+\+\+|---|\+[^+]|-[^-])' | head -80; } || true
echo "NOT LANDED: the lines marked + are on origin/$branch and not on origin/$target" >&2
exit 1
