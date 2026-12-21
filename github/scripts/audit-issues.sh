#!/usr/bin/env bash
# Audits the tracker. Prints nothing and exits 0 when it is healthy; otherwise one line per
# finding and exit 1. Run at the start of a session and before reporting progress.
#
#   audit-issues.sh            # all checks
#   audit-issues.sh --summary  # also print open issues per status
. "$(dirname "$0")/lib.sh"

summary=0; [ "${1:-}" = "--summary" ] && summary=1
found=0
report() { [ -n "$2" ] && { echo "$1: $2"; found=1; }; return 0; }

open=$(api_all "$API/issues?state=open" | only_issues)

# 1. no status / 2. two statuses
report "no status" "$(jq -r --arg p "$STATUS_PREFIX" \
  '[.[]|select([.labels[].name|startswith($p)]|any|not)|"#\(.number)"]|join(" ")' <<<"$open")"
report "two statuses" "$(jq -r --arg p "$STATUS_PREFIX" \
  '[.[]|select([.labels[].name|select(startswith($p))]|length>1)|"#\(.number)"]|join(" ")' <<<"$open")"

# 3. no priority
if [ -n "$PRIORITY_LABELS" ]; then
  report "no priority" "$(jq -r --arg l "$PRIORITY_LABELS" \
    '($l|split(" ")) as $ps|[.[]|select([.labels[].name|IN($ps[])]|any|not)|"#\(.number)"]|join(" ")' <<<"$open")"
fi

# 4. no area
if [ -n "$AREA_PREFIX" ]; then
  report "no area" "$(jq -r --arg p "$AREA_PREFIX" \
    '[.[]|select([.labels[].name|startswith($p)]|any|not)|"#\(.number)"]|join(" ")' <<<"$open")"
elif [ -n "$AREA_LABELS" ]; then
  report "no area" "$(jq -r --arg l "$AREA_LABELS" \
    '($l|split(" ")) as $as|[.[]|select([.labels[].name|IN($as[])]|any|not)|"#\(.number)"]|join(" ")' <<<"$open")"
fi

# 5. open PRs that name no issue
prs=$(api_all "$API/pulls?state=open")
report "PR names no issue" "$(jq -r \
  '[.[]|select((.body // "")|test("(Closes|Fixes|Refs|Resolves) #[0-9]+";"i")|not)|"#\(.number)"]|join(" ")' <<<"$prs")"

# 6. closed issues still marked as moving
for k in $STATUS_OPEN_ONLY; do
  l=$(status_label "$k") || continue; [ -n "$l" ] || continue
  closed=$(api_all "$API/issues?state=closed&labels=$(printf %s "$l" | jq -sRr @uri)" | only_issues)
  report "closed but $l" "$(jq -r '[.[]|"#\(.number)"]|join(" ")' <<<"$closed")"
done

# 7. blocked issues whose last comment is not a Status: note
if bl=$(status_label "$STATUS_BLOCKED_KEY") && [ -n "$bl" ]; then
  missing=""
  for n in $(jq -r --arg b "$bl" '.[]|select([.labels[].name]|index($b))|.number' <<<"$open"); do
    last=$(api_all "$API/issues/$n/comments" | jq -r '.[-1].body // ""')
    case "$last" in "Status:"*) ;; *) missing="$missing #$n" ;; esac
  done
  report "blocked without a Status: note" "${missing# }"
fi

if [ $summary = 1 ]; then
  jq -r --arg p "$STATUS_PREFIX" \
    '"open by status: " + ([.[].labels[].name|select(startswith($p))]|group_by(.)|map("\(.[0])=\(length)")|join("  ")) + "  (open total \(length))"' <<<"$open"
fi
exit $found
