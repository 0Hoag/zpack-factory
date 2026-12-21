#!/usr/bin/env bash
# For each top-level opencode session: how many compactions, how many were followed by a re-read of the rules
# (a factory-* skill, AGENTS.md, FIVE-MINUTES, ROLES, ROADMAP, handoff.sh --last) within the next 8 assistant
# messages, and how many idle stops ended on a question. Read only. Talks to the local server through `opencode api`.
#
#   audit-compaction.sh [--dir <substring>] [--min-compactions N] [session-id...]
#
# With no session id it takes every top-level session (--dir narrows by directory). Pages through the whole
# history of each session, so a long one takes a while. Needs opencode and jq; not .factory.env or glab.
set -euo pipefail

die() { echo "error: $*" >&2; exit 2; }

OC="${OPENCODE_BIN:-}"
[ -n "$OC" ] || OC=$(command -v opencode || true)
[ -n "$OC" ] || { [ -x "$HOME/.opencode/bin/opencode" ] && OC="$HOME/.opencode/bin/opencode"; }
[ -n "$OC" ] || die "opencode not found (set OPENCODE_BIN)"
command -v jq >/dev/null || die "jq not found"

dir=""; min=0; ids=()
while [ $# -gt 0 ]; do
  case "$1" in
    --dir) dir="${2:?usage: --dir <substring>}"; shift ;;
    --min-compactions) min="${2:?usage: --min-compactions N}"; shift ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    ses_*) ids+=("$1") ;;
    *) die "unknown argument: $1" ;;
  esac
  shift
done

if [ ${#ids[@]} -eq 0 ]; then
  while IFS= read -r id; do ids+=("$id"); done < <("$(dirname "$0")/sessions.sh" list --top --json |
    jq -r --arg d "$dir" '.[] | select(($d == "") or (.dir | contains($d))) | .id')
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# messages <id> -> every message of the session, one JSON object per line
messages() {
  local id=$1 cur="" q n
  while :; do
    q="/api/session/$id/message?limit=100"; [ -n "$cur" ] && q="$q&cursor=$cur"
    "$OC" api get "$q" >"$tmp/page.json" || die "GET $q failed"
    n=$(jq '.data | length' "$tmp/page.json")
    [ "$n" -gt 0 ] || break
    jq -c '.data[]' "$tmp/page.json"
    [ "$n" -lt 100 ] && break
    cur=$(jq -r '.cursor.next // empty' "$tmp/page.json")
    [ -n "$cur" ] || break
  done
}

re='factory-resume|factory-handoff|AGENTS\.md|FIVE-MINUTES|ROLES\.md|ROADMAP|handoff\.sh --last|"skill"'
printf '%-10s %6s %11s %9s %8s %s\n' session msgs compactions reorient idles/? skills
tot_c=0; tot_r=0
for id in "${ids[@]}"; do
  messages "$id" >"$tmp/m.ndjson"
  line=$(jq -s -r --arg re "$re" '
    sort_by(.time.created) as $m
    | ([$m[] | select(.type == "compaction") | .time.created]) as $c
    | [$m[] | select(.type == "assistant")] as $a
    | ($c | map(. as $t
        | [$a[] | select(.time.created > $t)][0:8]
        | [.[] | .content[]? | select(.type == "tool") | (.name + " " + ((.state.input | tostring) | .[0:300]))]
        | map(select(test($re))) | length > 0)) as $r
    | ([$a[] | .content[]? | select(.type == "tool" and .name == "skill") | .state.input.id // ""]
        | map(select(startswith("factory"))) | length) as $sk
    | [range(0; $m | length) | select($m[.].type == "idle")] as $idle
    | ([$idle[] | . as $i
        | ([range(0; $i) | select($m[.].type == "assistant")] | last) as $j
        | select($j != null)
        | ([$m[$j].content[]? | select(.type == "text") | .text] | last // "")
        | select(test("\\?\\s*$"))] | length) as $q
    | "\($m | length) \($c | length) \($r | map(select(.)) | length) \($idle | length)/\($q) \($sk)"' "$tmp/m.ndjson")
  read -r msgs comp reor idleq sk <<<"$line"
  [ "$comp" -ge "$min" ] || continue
  printf '%-10s %6s %11s %9s %8s %s\n' "${id:4:8}" "$msgs" "$comp" "$reor" "$idleq" "$sk"
  tot_c=$((tot_c + comp)); tot_r=$((tot_r + reor))
done
echo "compactions $tot_c, followed by a re-read of the rules: $tot_r"
