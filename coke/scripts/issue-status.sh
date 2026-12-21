#!/usr/bin/env bash
# Sets the status of a GitLab issue in one step: removes every other status label, adds the new
# one, posts a `Status:` note, and closes the issue for the done key. Scoped labels are not
# exclusive on GitLab CE/Free, so adding a status label alone leaves the issue in two columns.
#
#   issue-status.sh <issue> <status-key> "<note>" [--dry-run]
#   issue-status.sh 12 in-progress "started, branch fix/x"
#   issue-status.sh 12 done "merged !40 as 1a2b3c4"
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

json=$(glab api "$API/issues/$issue") || die "cannot read issue #$issue in $GITLAB_PROJECT"
current=$(jq -r --arg p "$STATUS_PREFIX" '[.labels[]|select(startswith($p))]|join(",")' <<<"$json")
remove=$(jq -r --arg p "$STATUS_PREFIX" --arg t "$target" '[.labels[]|select(startswith($p) and . != $t)]|join(",")' <<<"$json")
state=$(jq -r .state <<<"$json")

echo "#$issue ($state): [${current:-no status}] -> ${target:-no status}$([ $closing = 1 ] && echo ', close')"
echo "note: Status: $note"
[ $dry = 1 ] && exit 0

put=(-X PUT "$API/issues/$issue")
[ -n "$remove" ] && put+=(-f "remove_labels=$remove")
[ -n "$target" ] && put+=(-f "add_labels=$target")
[ $closing = 1 ] && [ "$state" = "opened" ] && put+=(-f "state_event=close")
[ $closing = 0 ] && [ "$state" = "closed" ] && put+=(-f "state_event=reopen")
if [ ${#put[@]} -gt 2 ]; then glab api "${put[@]}" >/dev/null; fi
glab api -X POST "$API/issues/$issue/notes" -f "body=Status: $note" >/dev/null

after=$(glab api "$API/issues/$issue" | jq -r --arg p "$STATUS_PREFIX" '"\(.state) [\([.labels[]|select(startswith($p))]|join(","))]"')
echo "now: $after"
