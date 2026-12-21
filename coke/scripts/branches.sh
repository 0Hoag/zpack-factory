#!/usr/bin/env bash
# Finds the branches that make a repository untidy: stale ones, and ones that hold work with no MR.
# Read-only unless --delete. Prints nothing and exits 0 when the repository is clean.
#
#   branches.sh              # report
#   branches.sh --delete     # delete the STALE branches (remote and local) and nothing else
#   branches.sh --summary    # also print how many of each class
#
# Classes, one line each:
#   STALE      a finished feature branch: no open MR, it was the source of a merged MR, and nothing on it would be lost
#              (its tip is on the base or default branch, or it is exactly the head of a merged MR, which also covers squash
#              merges). `--delete` removes it.
#   ON-BASE    already on the base branch but never the source of any MR: a leftover or a long-lived branch? Reported,
#              never deleted.
#   NO-MR      commits that exist nowhere else and no MR at all: lost work waiting to happen. Push it and open a draft
#              MR, or delete it on purpose; this script never does.
#   ABANDONED  a closed, unmerged MR and commits that exist nowhere else. The owner decides.
#   LOCAL-ONLY a local branch with commits that are on no remote branch and no MR.
# Never touched: the base and default branches, protected branches, `KEEP_BRANCHES` (a space-separated list of names or
# globs in .factory.env), any branch that is the TARGET of an MR in any state (staging, production and the like are
# long-lived and are targets), a branch with an open MR, the branch you are on, and any branch checked out in a worktree
# (worktrees.sh and prune-worktrees.sh handle those). Without evidence that a branch finished an MR it is only reported.
# A remote branch is deleted only if it still points at the commit that was checked, so a push made meanwhile is safe.
. "$(dirname "$0")/lib.sh"

delete=0; summary=0
for a in "$@"; do
  case "$a" in
    --delete) delete=1 ;;
    --summary) summary=1 ;;
    -h|--help) sed -n '2,26p' "$0"; exit 0 ;;
    *) die "unknown argument: $a" ;;
  esac
done
git rev-parse --git-dir >/dev/null 2>&1 || die "not inside a git checkout"
timeout 60 git fetch origin --prune --quiet 2>/dev/null || echo "warning: fetch failed, the report may be stale" >&2

KEEP_BRANCHES="${KEEP_BRANCHES:-}"
prot=$(glab api "$API/protected_branches" | jq -r '.[].name')
mrs=$(api_all "$API/merge_requests?state=all")
[ "$(glab api "$API" | jq -r '.remove_source_branch_after_merge')" = "true" ] \
  || echo "warning: this project does not remove the source branch after a merge; ask the owner to turn on remove_source_branch_after_merge" >&2

targets=$(jq -r '[.[].target_branch]|unique|.[]' <<<"$mrs")
kept() { # 0 when the branch must never be touched
  local n="$1" p
  { [ "$n" = "$BASE_BRANCH" ] || [ "$n" = "$DEFAULT_BRANCH" ]; } && return 0
  grep -qxF -- "$n" <<<"$targets" && return 0
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    # shellcheck disable=SC2254  # the patterns are globs on purpose
    case "$n" in $p) return 0 ;; esac
  done <<<"$prot"$'\n'"$(tr ' ' '\n' <<<"$KEEP_BRANCHES")"
  return 1
}
on_base() { git merge-base --is-ancestor "$1" "origin/$BASE_BRANCH" 2>/dev/null || git merge-base --is-ancestor "$1" "origin/$DEFAULT_BRANCH" 2>/dev/null; }
mr_count() { jq -r --arg b "$1" --arg s "$2" '[.[]|select(.source_branch==$b and .state==$s)]|length' <<<"$mrs"; }
merged_any() { jq -r --arg b "$1" '[.[]|select(.source_branch==$b and .state=="merged")]|length' <<<"$mrs"; }
merged_head() { jq -r --arg b "$1" --arg t "$2" '[.[]|select(.source_branch==$b and .state=="merged" and .sha==$t)][0].iid // empty' <<<"$mrs"; }

found=0; n_stale=0; n_onbase=0; n_nomr=0; n_aband=0; n_local=0; n_deleted=0
say() { printf '%-10s %s\n' "$1" "$2"; }

# ---- remote branches
while IFS='|' read -r b tip date; do
  [ "$b" = "HEAD" ] && continue
  kept "$b" && continue
  [ "$(mr_count "$b" opened)" -gt 0 ] && continue
  behind=$(git rev-list --count "$tip..origin/$BASE_BRANCH" 2>/dev/null || echo "?")
  m=$(merged_head "$b" "$tip"); mg=$(merged_any "$b")
  if [ -n "$m" ] || { on_base "$tip" && [ "$mg" -gt 0 ]; }; then
    why="last commit $date, $behind behind $BASE_BRANCH"; [ -n "$m" ] && why="$why, head of merged !$m"
    if [ "$delete" = 1 ]; then
      now=$(git ls-remote origin "refs/heads/$b" | cut -f1)
      if [ "$now" = "$tip" ] && git push origin --delete "$b" --quiet 2>/dev/null; then say deleted "origin/$b ($why)"; n_deleted=$((n_deleted+1)); continue; fi
      say STALE "origin/$b  ($why)  -- could not delete it (moved or no permission)"; n_stale=$((n_stale+1)); found=1
    else
      say STALE "origin/$b  ($why)"; n_stale=$((n_stale+1)); found=1
    fi
  elif on_base "$tip"; then
    say ON-BASE "origin/$b  (last commit $date, already on $BASE_BRANCH, never the source of an MR)"; n_onbase=$((n_onbase+1)); found=1
  elif [ "$(mr_count "$b" closed)" -gt 0 ]; then
    say ABANDONED "origin/$b  (last commit $date, a closed MR, $(git rev-list --count "origin/$BASE_BRANCH..$tip") commit(s) not on $BASE_BRANCH)"; n_aband=$((n_aband+1)); found=1
  else
    say NO-MR "origin/$b  (last commit $date, $(git rev-list --count "origin/$BASE_BRANCH..$tip") commit(s) not on $BASE_BRANCH, no MR)"; n_nomr=$((n_nomr+1)); found=1
  fi
done < <(git for-each-ref --format='%(refname:strip=3)|%(objectname)|%(committerdate:short)' refs/remotes/origin)

# ---- local branches
cur=$(git branch --show-current)
wtb=$(git worktree list --porcelain | sed -n 's#^branch refs/heads/##p')
while IFS='|' read -r b tip track; do
  [ "$b" = "$cur" ] && continue
  kept "$b" && continue
  grep -qx -- "$b" <<<"$wtb" && continue
  [ "$(mr_count "$b" opened)" -gt 0 ] && continue
  m=$(merged_head "$b" "$tip"); mg=$(merged_any "$b")
  if [ -n "$m" ] || { on_base "$tip" && { [ "$mg" -gt 0 ] || [ "$track" = "[gone]" ]; }; }; then
    if [ "$delete" = 1 ] && git branch -D -q "$b" 2>/dev/null; then say deleted "local $b"; n_deleted=$((n_deleted+1)); continue; fi
    say STALE "local $b  (tip already on $BASE_BRANCH${m:+, head of merged !$m}${track:+, upstream $track})"; n_stale=$((n_stale+1)); found=1
  elif on_base "$tip"; then
    say ON-BASE "local $b  (already on $BASE_BRANCH, never the source of an MR)"; n_onbase=$((n_onbase+1)); found=1
  elif ! grep -q . < <(git branch -r --contains "$tip" 2>/dev/null); then
    say LOCAL-ONLY "local $b  ($(git rev-list --count "origin/$BASE_BRANCH..$tip") commit(s) on no remote branch)"; n_local=$((n_local+1)); found=1
  fi
done < <(git for-each-ref --format='%(refname:short)|%(objectname)|%(upstream:track)' refs/heads)

if [ "$summary" = 1 ]; then
  echo "summary: stale=$n_stale on-base=$n_onbase no-mr=$n_nomr abandoned=$n_aband local-only=$n_local deleted=$n_deleted"
fi
exit $found
