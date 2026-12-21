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

open=$(api_all "$API/issues?state=opened")

# 1. no status / 2. two statuses
report "no status" "$(jq -r --arg p "$STATUS_PREFIX" \
  '[.[]|select([.labels[]|startswith($p)]|any|not)|"#\(.iid)"]|join(" ")' <<<"$open")"
report "two statuses" "$(jq -r --arg p "$STATUS_PREFIX" \
  '[.[]|select([.labels[]|select(startswith($p))]|length>1)|"#\(.iid)"]|join(" ")' <<<"$open")"

# 3. no priority
if [ -n "$PRIORITY_LABELS" ]; then
  report "no priority" "$(jq -r --arg l "$PRIORITY_LABELS" \
    '($l|split(" ")) as $ps|[.[]|select([.labels[]|IN($ps[])]|any|not)|"#\(.iid)"]|join(" ")' <<<"$open")"
fi

# 4. no area
if [ -n "$AREA_PREFIX" ]; then
  report "no area" "$(jq -r --arg p "$AREA_PREFIX" \
    '[.[]|select([.labels[]|startswith($p)]|any|not)|"#\(.iid)"]|join(" ")' <<<"$open")"
elif [ -n "$AREA_LABELS" ]; then
  report "no area" "$(jq -r --arg l "$AREA_LABELS" \
    '($l|split(" ")) as $as|[.[]|select([.labels[]|IN($as[])]|any|not)|"#\(.iid)"]|join(" ")' <<<"$open")"
fi

# 5. open MRs that name no issue
mrs=$(api_all "$API/merge_requests?state=opened")
report "MR names no issue" "$(jq -r \
  '[.[]|select((.description // "")|test("(Closes|Fixes|Refs|Resolves) #[0-9]+";"i")|not)|"!\(.iid)"]|join(" ")' <<<"$mrs")"

# 6. closed issues still marked as moving
for k in $STATUS_OPEN_ONLY; do
  l=$(status_label "$k") || continue; [ -n "$l" ] || continue
  closed=$(api_all "$API/issues?state=closed&labels=$(printf %s "$l" | jq -sRr @uri)")
  report "closed but $l" "$(jq -r '[.[]|"#\(.iid)"]|join(" ")' <<<"$closed")"
done

# 7. blocked issues whose last note is not a Status: note
if bl=$(status_label "$STATUS_BLOCKED_KEY") && [ -n "$bl" ]; then
  missing=""
  for iid in $(jq -r --arg b "$bl" '.[]|select(.labels|index($b))|.iid' <<<"$open"); do
    last=$(glab api "$API/issues/$iid/notes?sort=desc&order_by=created_at&per_page=20" \
      | jq -r '[.[]|select(.system|not)][0].body // ""')
    case "$last" in "Status:"*) ;; *) missing="$missing #$iid" ;; esac
  done
  report "blocked without a Status: note" "${missing# }"
fi

if [ $summary = 1 ]; then
  jq -r --arg p "$STATUS_PREFIX" \
    '"open by status: " + ([.[].labels[]|select(startswith($p))]|group_by(.)|map("\(.[0])=\(length)")|join("  ")) + "  (open total \(length))"' <<<"$open"
fi
exit $found
