#!/usr/bin/env bash
# Posts a handoff note on a `handoff` issue after checking it has the five headings.
#
#   handoff.sh <issue> <file|->  [--dry-run]
#   handoff.sh --template          # prints an empty note to fill
#   handoff.sh --last <issue>      # prints the last handoff note (what the next session reads)
. "$(dirname "$0")/lib.sh"

HEADINGS="DONE IN_FLIGHT NEXT BLOCKED_ON NOT_COVERED"
template() {
  cat <<EOF
Status: handoff $(date +%F) by <session / role>
DONE        <what merged (MR !n, sha), what was verified and how>
IN FLIGHT   <branches with commits, open MRs, worktrees still on disk (should be none)>
NEXT        <next steps in order, each with the command that starts it>
BLOCKED ON  <what only the owner or another team can do, with its issue>
NOT COVERED <what was skipped and why>
EOF
}

case "${1:-}" in
  --template) template; exit 0 ;;
  --last)
    [[ "${2:-}" =~ ^[0-9]+$ ]] || die "usage: handoff.sh --last <issue>"
    glab api "$API/issues/$2/notes?sort=desc&order_by=created_at&per_page=50" \
      | jq -r '[.[]|select(.body|startswith("Status: handoff"))][0] | if . then "\(.created_at) \(.author.username)\n\(.body)" else "no handoff note yet" end'
    exit 0 ;;
esac

issue="${1:-}"; src="${2:-}"; dry=0; [ "${3:-}" = "--dry-run" ] && dry=1
[[ "$issue" =~ ^[0-9]+$ ]] && [ -n "$src" ] || die "usage: handoff.sh <issue> <file|-> [--dry-run]"
body=$(cat "$src")

missing=""
for h in $HEADINGS; do
  grep -qE "^${h//_/ }([[:space:]]|$)" <<<"$body" || missing="$missing ${h//_/ }"
done
grep -qE '^Status: handoff ' <<<"$body" || missing="$missing 'Status: handoff <date> by <who>'"
grep -qE '<(what|branches|next|session)' <<<"$body" && missing="$missing (template placeholders left)"
[ -z "$missing" ] || die "note is missing:$missing"

labels=$(glab api "$API/issues/$issue" | jq -r '.labels|join(",")')
case ",$labels," in *",$HANDOFF_LABEL,"*) ;; *) die "#$issue is not labelled $HANDOFF_LABEL" ;; esac

if [ $dry = 1 ]; then echo "would post on #$issue:"; echo "$body"; exit 0; fi
glab api -X POST "$API/issues/$issue/notes" -f "body=$body" | jq -r '"posted note \(.id) on #'"$issue"'"'
