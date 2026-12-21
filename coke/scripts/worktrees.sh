#!/usr/bin/env bash
# List and remove the extra git worktrees of this repository, safely. Pure git: needs no glab, no settings file.
#
#   worktrees.sh                  list them, each with whether it is safe to remove and why not
#   worktrees.sh --remove <path>  remove ONE worktree if it is safe; never forces
#   add --no-fetch to skip the `git fetch origin --prune` that runs first
#
# Safe means all of: not the main checkout, not locked, no uncommitted or untracked files, and its HEAD is contained in a remote-tracking branch (pushed, or already merged).
# Run from inside the worktree you are removing, --remove still works: git runs from the main checkout, and the script says to
# `cd` there (your shell is left in a directory that no longer exists). `list` marks the one you stand in as KEEP.
# The fetch matters: with a stale ref, a branch the remote has since deleted would still look pushed.
# The branch itself is kept. To sweep merged worktrees and their branches across repositories, the coordinator or
# the owner uses prune-worktrees.sh --apply <repo>; this script is for removing your own worktree.
set -euo pipefail

mode=list; target=""; fetch=1
while [ $# -gt 0 ]; do
  case "$1" in
    --remove) mode=remove; target="${2:?usage: worktrees.sh --remove <path>}"; shift ;;
    --no-fetch) fetch=0 ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    *) echo "error: unknown argument: $1" >&2; exit 2 ;;
  esac
  shift
done

git rev-parse --git-dir >/dev/null 2>&1 || { echo "error: not inside a git checkout" >&2; exit 2; }
[ "$fetch" = 1 ] && { timeout 60 git fetch origin --prune --quiet 2>/dev/null || echo "warning: fetch failed, remote refs may be stale" >&2; }

here=$(pwd -P)
# path<TAB>branch<TAB>locked(0/1), main checkout first
entries=$(git worktree list --porcelain | awk -v RS= -F'\n' '{
  p=""; b="(detached)"; l=0
  for (i=1;i<=NF;i++) {
    if ($i ~ /^worktree /) p=substr($i,10)
    else if ($i ~ /^branch /) { b=substr($i,8); sub("^refs/heads/","",b) }
    else if ($i ~ /^locked/) l=1
  }
  print p "\t" b "\t" l }')
main=$(printf '%s\n' "$entries" | head -1 | cut -f1)

# prints "safe" or the reason it is not
verdict() {
  local p="$1" locked="$2" n
  [ "$locked" = 1 ] && { echo "locked"; return; }
  [ "$mode" = list ] && case "$here/" in "$p"/*) echo "you are standing in it (--remove works from here and tells you where to cd)"; return ;; esac
  n=$(git -C "$p" status --porcelain 2>/dev/null | wc -l)
  [ "$n" -gt 0 ] && { echo "$n uncommitted or untracked file(s)"; return; }
  if [ -z "$(git -C "$p" branch -r --contains HEAD 2>/dev/null | head -1)" ]; then
    echo "commits on no remote branch (push them, or they are lost; squash-merged or rebased? use prune-worktrees.sh)"; return
  fi
  echo safe
}

rc=0; extra=0
while IFS=$'\t' read -r p b l; do
  [ "$p" = "$main" ] && continue
  extra=$((extra+1))
  v=$(verdict "$p" "$l")
  case "$mode" in
    list) printf '%-6s %s  [%s]%s\n' "$([ "$v" = safe ] && echo safe || echo KEEP)" "$p" "$b" "$([ "$v" = safe ] || echo "  -- $v")" ;;
    remove)
      [ "$(cd "$p" 2>/dev/null && pwd -P || echo "$p")" = "$(cd "$target" 2>/dev/null && pwd -P || echo "$target")" ] || continue
      if [ "$v" = safe ]; then
        git -C "$main" worktree remove "$p" && echo "removed $p (branch $b kept)"
        case "$here/" in "$p"/*) echo "your shell was inside it: run  cd $main" ;; esac
      else echo "refused: $p -- $v" >&2; rc=1; fi
      target_seen=1 ;;
  esac
done <<<"$entries"

[ "$mode" = remove ] && [ -z "${target_seen:-}" ] && { echo "error: $target is not an extra worktree of this repository" >&2; exit 2; }
[ "$mode" = list ] && echo "$extra extra worktree(s)"
exit $rc
