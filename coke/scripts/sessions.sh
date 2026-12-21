#!/usr/bin/env bash
# List the sessions of the local opencode server, and send a queued note to chosen ones. Talks to the server
# through `opencode api` (same discovery and authentication as the TUI), so it needs no token, no glab, no settings file.
#
#   sessions.sh [list] [--top] [--running] [--idle-days N] [--dir <substring>] [--json]
#                                   one line per session: state, kind, last update, cost, id, directory, title
#                                   --top keeps top-level sessions only (what the sidebar shows); the others are subagents (kind sub)
#   sessions.sh nudge <session-id>... (--text "<note>" | --file <path>) [--apply]
#                                   queue a synthetic note in each session; dry run unless --apply
#
# list is read only. nudge only ever sends to top-level sessions: a subagent belongs to its parent and is refused,
# there is no override. It sends nothing without --apply, delivers with "queue" (after the session's current turn,
# never in the middle of a tool call) and does not wake an idle session unless you add --resume.
# A note makes the agent act, so word it as read only ("report, change nothing") and try it on one idle session first.
# The binary is $OPENCODE_BIN, else `opencode` on PATH, else ~/.opencode/bin/opencode.
set -euo pipefail

die() { echo "error: $*" >&2; exit 2; }

OC="${OPENCODE_BIN:-}"
[ -n "$OC" ] || OC=$(command -v opencode || true)
[ -n "$OC" ] || { [ -x "$HOME/.opencode/bin/opencode" ] && OC="$HOME/.opencode/bin/opencode"; }
[ -n "$OC" ] || die "opencode not found (set OPENCODE_BIN)"
command -v jq >/dev/null || die "jq not found"

# all_sessions -> one JSON array over every page of GET /api/session
all_sessions() {
  local cursor="" out='[]' q chunk n page="${SESSIONS_PAGE:-100}"
  while :; do
    q="/api/session?limit=$page"; [ -n "$cursor" ] && q="$q&cursor=$cursor"
    chunk=$("$OC" api get "$q") || die "GET $q failed (is the service up? opencode service status)"
    n=$(jq '.data | length' <<<"$chunk")
    [ "$n" -gt 0 ] || break
    out=$(jq -s '.[0] + .[1].data' <(printf %s "$out") <(printf %s "$chunk"))
    [ "$n" -lt "$page" ] && break
    cursor=$(jq -r '.cursor.next // empty' <<<"$chunk")
    [ -n "$cursor" ] || break
  done
  printf %s "$out"
}

running_ids() { "$OC" api get /api/session/active | jq -c '.data | keys'; }

cmd=list
case "${1:-}" in list|nudge) cmd=$1; shift ;; -h|--help) sed -n '2,16p' "$0"; exit 0 ;; esac

if [ "$cmd" = list ]; then
  only_running=0; idle_days=""; dir=""; json=0; top=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --top) top=1 ;;
      --running) only_running=1 ;;
      --idle-days) idle_days="${2:?usage: --idle-days N}"; shift ;;
      --dir) dir="${2:?usage: --dir <substring>}"; shift ;;
      --json) json=1 ;;
      -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
      *) die "unknown argument: $1" ;;
    esac
    shift
  done
  now_ms=$(( $(date +%s) * 1000 ))
  rows=$(jq -c --argjson run "$(running_ids)" --argjson now "$now_ms" --argjson only "$only_running" --argjson top "$top" \
    --arg idle "$idle_days" --arg dir "$dir" '
    map({id, parent: .parentID, title: (.title // "-"), dir: (.location.directory // "-"), cost: (.cost // 0),
         updated: .time.updated, running: (.id as $i | $run | index($i) != null),
         idle_days: (($now - .time.updated) / 86400000 | floor)})
    | map(select(($only == 0 or .running) and ($top == 0 or .parent == null)
                 and ($idle == "" or .idle_days >= ($idle | tonumber))
                 and ($dir == "" or (.dir | contains($dir)))))
    | sort_by(.updated) | reverse' <<<"$(all_sessions)")
  if [ "$json" = 1 ]; then printf '%s\n' "$rows"; exit 0; fi
  jq -r '.[] | [(if .running then "RUN" else "idle" end), (if .parent == null then "top" else "sub" end), (.updated / 1000 | strftime("%m-%d %H:%M")),
       (.idle_days | tostring) + "d", ((.cost * 100 | round) / 100 | tostring), .id, .dir, .title] | @tsv' <<<"$rows" \
    | column -t -s "$(printf '\t')"
  jq -r '"\(length) session(s), \(map(select(.running)) | length) running, cost \((map(.cost) | add // 0) * 100 | round / 100)"' <<<"$rows"
  exit 0
fi

# nudge
text=""; file=""; apply=0; resume=false; ids=()
while [ $# -gt 0 ]; do
  case "$1" in
    --text) text="${2:?usage: --text <note>}"; shift ;;
    --file) file="${2:?usage: --file <path>}"; shift ;;
    --apply) apply=1 ;;
    --resume) resume=true ;;
    -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
    -*) die "unknown argument: $1" ;;
    *) ids+=("$1") ;;
  esac
  shift
done
[ "${#ids[@]}" -gt 0 ] || die "give at least one session id"
[ -z "$text" ] || [ -z "$file" ] || die "use --text or --file, not both"
[ -z "$file" ] || { [ -f "$file" ] || die "no such file: $file"; text=$(cat "$file"); }
[ -n "$text" ] || die "give the note with --text or --file"

known=$(all_sessions | jq -c 'map({(.id): (.parentID // "")}) | add')
rc=0
for id in "${ids[@]}"; do
  jq -e --arg i "$id" 'has($i)' <<<"$known" >/dev/null || { echo "skip  $id: not a known session" >&2; rc=1; continue; }
  parent=$(jq -r --arg i "$id" '.[$i]' <<<"$known")
  [ -z "$parent" ] || { echo "skip  $id: subagent of $parent, nudge the parent instead" >&2; rc=1; continue; }
  body=$(jq -nc --arg t "$text" --argjson r "$resume" \
    '{text: $t, description: "sessions.sh nudge", delivery: "queue", resume: $r, metadata: {source: "sessions.sh"}}')
  if [ "$apply" = 1 ]; then
    if "$OC" api post "/api/session/$id/synthetic" --data "$body" >/dev/null; then echo "sent  $id"; else echo "FAIL  $id" >&2; rc=1; fi
  else
    echo "would send to $id (resume=$resume, delivery=queue): $(printf %s "$text" | head -c 100)"
  fi
done
[ "$apply" = 1 ] || echo "dry run: nothing sent; add --apply"
exit $rc
