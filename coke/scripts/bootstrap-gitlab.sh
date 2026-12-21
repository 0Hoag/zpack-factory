#!/usr/bin/env bash
# Creates the labels and the board lists the method needs. Additive only: never renames,
# recolours or deletes a label, never touches issues. Dry run by default.
#
#   bootstrap-gitlab.sh            # show what would be created
#   bootstrap-gitlab.sh --apply    # create it
. "$(dirname "$0")/lib.sh"

apply=0; [ "${1:-}" = "--apply" ] && apply=1
existing=$(api_all "$API/labels")
has_label() { jq -e --arg n "$1" 'any(.[]; .name==$n)' <<<"$existing" >/dev/null; }

make_label() { # name color description
  if has_label "$1"; then echo "label exists:  $1"; return; fi
  if [ $apply = 1 ]; then
    glab api -X POST "$API/labels" -f "name=$1" -f "color=$2" -f "description=$3" >/dev/null
    echo "label created: $1"
  else echo "would create label: $1 ($2)"; fi
}

read -r -a scol <<<"${STATUS_COLORS:-#9e9e9e #f0ad4e #6f42c1 #d9534f #5cb85c}"
i=0; status_list=()
for pair in $STATUS_LABELS; do
  key=${pair%%=*}; l=${pair#*=}
  [ -n "$l" ] && { make_label "$l" "${scol[$i]:-#6699cc}" "status: $key (one status per open issue; remove the old one when adding a new one)"; status_list+=("$l"); }
  i=$((i + 1))
done
read -r -a pcol <<<"${PRIORITY_COLORS:-#d9534f #f0ad4e #6699cc}"
i=0; for l in $PRIORITY_LABELS; do make_label "$l" "${pcol[$i]:-#6699cc}" "priority (exactly one per open issue)"; i=$((i + 1)); done
for l in $AREA_LABELS; do make_label "$l" "#6699cc" "area"; done
make_label "$HANDOFF_LABEL" "${HANDOFF_COLOR:-#5843ad}" "the last note is the current state of a stream of work, for the next session"

# Board: reuse BOARD_NAME, else the first board, else create one.
boards=$(glab api "$API/boards")
bid=$(jq -r --arg n "${BOARD_NAME:-Development}" '([.[]|select(.name==$n)][0] // .[0] // {}).id // empty' <<<"$boards")
if [ -z "$bid" ]; then
  if [ $apply = 1 ]; then
    bid=$(glab api -X POST "$API/boards" -f "name=${BOARD_NAME:-Development}" | jq -r .id)
    echo "board created: ${BOARD_NAME:-Development} ($bid)"
  else echo "would create board: ${BOARD_NAME:-Development}"; fi
fi
lists='[]'; [ -n "$bid" ] && lists=$(glab api "$API/boards/$bid/lists")
[ -n "$bid" ] && echo "board: $(jq -r --arg i "$bid" '.[]|select((.id|tostring)==$i)|.name' <<<"$boards") ($bid)"
for l in "${status_list[@]}"; do
  if jq -e --arg n "$l" 'any(.[]; .label.name==$n)' <<<"$lists" >/dev/null; then echo "list exists:   $l"; continue; fi
  if [ $apply = 1 ] && [ -n "$bid" ]; then
    lid=$(glab api "$API/labels/$(printf %s "$l" | jq -sRr @uri)" | jq -r .id)
    glab api -X POST "$API/boards/$bid/lists" -f "label_id=$lid" >/dev/null
    echo "list created:  $l"
  else echo "would add list: $l"; fi
done
[ $apply = 1 ] || echo "(dry run: --apply to create)"
