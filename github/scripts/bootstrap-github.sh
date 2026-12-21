#!/usr/bin/env bash
# Creates the labels the method needs. Additive only: never renames, recolours or deletes a label,
# never touches issues. Dry run by default.
#
#   bootstrap-github.sh            # show what would be created
#   bootstrap-github.sh --apply    # create it
#
# Boards: GitHub Projects need the `project` token scope and live outside the repository, so this
# script does not create one. Make a Project in the web UI, group it by label or add a Status field,
# or just filter: gh issue list --label "<status label>".
. "$(dirname "$0")/lib.sh"

apply=0; [ "${1:-}" = "--apply" ] && apply=1
existing=$(api_all "$API/labels")
has_label() { jq -e --arg n "$1" 'any(.[]; .name==$n)' <<<"$existing" >/dev/null; }

make_label() { # name color description
  if has_label "$1"; then echo "label exists:  $1"; return; fi
  if [ $apply = 1 ]; then
    gh label create "$1" -R "$GITHUB_REPO" --color "${2#\#}" --description "$3" >/dev/null
    echo "label created: $1"
  else echo "would create label: $1 ($2)"; fi
}

read -r -a scol <<<"${STATUS_COLORS:-#9e9e9e #f0ad4e #6f42c1 #d9534f #5cb85c}"
i=0
for pair in $STATUS_LABELS; do
  key=${pair%%=*}; l=${pair#*=}
  [ -n "$l" ] && make_label "$l" "${scol[$i]:-#6699cc}" "status: $key (one status per open issue)"
  i=$((i + 1))
done
read -r -a pcol <<<"${PRIORITY_COLORS:-#d9534f #f0ad4e #6699cc}"
i=0; for l in $PRIORITY_LABELS; do make_label "$l" "${pcol[$i]:-#6699cc}" "priority (exactly one per open issue)"; i=$((i + 1)); done
for l in $AREA_LABELS; do make_label "$l" "#6699cc" "area"; done
make_label "$HANDOFF_LABEL" "${HANDOFF_COLOR:-#5843ad}" "the last comment is the current state of a stream of work, for the next session"
[ $apply = 1 ] || echo "(dry run: --apply to create)"
