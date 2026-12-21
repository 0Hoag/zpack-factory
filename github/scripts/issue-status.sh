#!/usr/bin/env bash
# Sets the status of a GitHub issue in one step: removes every other status label, adds the new
# one, posts a `Status:` note, and closes the issue for the done key. GitHub labels are never
# exclusive, so adding a status label alone leaves the issue with two statuses.
#
#   issue-status.sh <issue> <status-key> "<note>" [--dry-run]
#   issue-status.sh 12 in-progress "started, branch fix/x"
#   issue-status.sh 12 done "merged #40 as 1a2b3c4"
#
# The note is required: the label is the index, the note is the record. For the blocked key the
# note must name the obstacle, who can clear it, and what "cleared" looks like.
. "$(dirname "$0")/lib.sh"

dry=0; args=()
for a in "$@"; do [ "$a" = "--dry-run" ] && dry=1 || args+=("$a"); done
issue="${args[0]:-}"; key="${args[1]:-}"; note="${args[2]:-}"

[[ "$issue" =~ ^[0-9]+$ ]] || die "usage: issue-status.sh <issue> <$(status_keys| sed 's/ $//;s/ / | /g')> \"<note>\" [--dry-run]"
target=$(status_label "$key") || die "unknown status '$key' (known: $(status_keys))"
[ -n "$note" ] || die "a note is required (it becomes 'Status: <note>')"

last_key=$(status_keys | awk '{print $NF}')
closing=0; [ "$key" = "$last_key" ] && closing=1

json=$(gh api "$API/issues/$issue") || die "cannot read #$issue in $GITHUB_REPO"
jq -e 'has("pull_request")|not' <<<"$json" >/dev/null || die "#$issue is a pull request, not an issue"
current=$(jq -r --arg p "$STATUS_PREFIX" '[.labels[].name|select(startswith($p))]|join(",")' <<<"$json")
remove=$(jq -r --arg p "$STATUS_PREFIX" --arg t "$target" '[.labels[].name|select(startswith($p) and . != $t)]|join(",")' <<<"$json")
state=$(jq -r .state <<<"$json")

echo "#$issue ($state): [${current:-no status}] -> ${target:-no status}$([ $closing = 1 ] && echo ', close')"
echo "note: Status: $note"
[ $dry = 1 ] && exit 0

edit=(issue edit "$issue" -R "$GITHUB_REPO")
[ -n "$target" ] && edit+=(--add-label "$target")
if [ -n "$remove" ]; then
  IFS=',' read -r -a rm <<<"$remove"
  for l in "${rm[@]}"; do edit+=(--remove-label "$l"); done
fi
if [ ${#edit[@]} -gt 4 ]; then gh "${edit[@]}" >/dev/null; fi
[ $closing = 1 ] && [ "$state" = "open" ] && gh issue close "$issue" -R "$GITHUB_REPO" --reason completed >/dev/null
[ $closing = 0 ] && [ "$state" = "closed" ] && gh issue reopen "$issue" -R "$GITHUB_REPO" >/dev/null
gh issue comment "$issue" -R "$GITHUB_REPO" --body "Status: $note" >/dev/null

after=$(gh api "$API/issues/$issue" | jq -r --arg p "$STATUS_PREFIX" '"\(.state) [\([.labels[].name|select(startswith($p))]|join(","))]"')
echo "now: $after"
