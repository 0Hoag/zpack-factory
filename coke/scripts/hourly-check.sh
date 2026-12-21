#!/usr/bin/env bash
# shellcheck shell=bash
# Hourly host, scratch cleanup, GitLab delta, and OpenCode session check.
# Usage: scripts/hourly-check.sh [--dry-run]
# Env: FACTORY_HOURLY_PROJECTS (default: "your-group/your-project"), FACTORY_HOURLY_NOTE=1

set -euo pipefail

DRY_RUN=0
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help)
      echo "Usage: $0 [--dry-run]"
      exit 0
      ;;
    *)
      echo "error: unknown argument: $arg" >&2
      exit 2
      ;;
  esac
done

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/factory-hourly"
STATE_FILE="$STATE_DIR/state.json"
LAST_MD="$STATE_DIR/last.md"
HISTORY_LOG="$STATE_DIR/history.log"
PROJECTS="${FACTORY_HOURLY_PROJECTS:-your-group/your-project}"
NOTE_ENABLED="${FACTORY_HOURLY_NOTE:-0}"
NOW_EPOCH=$(date +%s)
NOW_ISO=$(date -u +%Y-%m-%dT%H:%M:%SZ)

mkdir -p "$STATE_DIR"

WARNINGS=()
DELTAS=()

# --- 1. Host metrics ---
LOAD_1M=$(awk '{print $1}' /proc/loadavg)
MEM_AVAIL_KB=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)
MEM_AVAIL_GIB=$(awk -v kb="$MEM_AVAIL_KB" 'BEGIN {printf "%.2f", kb / 1048576}')
TMP_USE_PCT=$(df -P /tmp | awk 'NR==2 {gsub(/%/, "", $5); print $5}')
SHM_USE_PCT=$(df -P /dev/shm | awk 'NR==2 {gsub(/%/, "", $5); print $5}')

if awk -v g="$MEM_AVAIL_GIB" 'BEGIN {exit !(g < 3.0)}'; then
  WARNINGS+=("Low MemAvailable: ${MEM_AVAIL_GIB} GiB (< 3.0 GiB)")
fi
if [ "$TMP_USE_PCT" -gt 70 ]; then
  WARNINGS+=("/tmp usage high: ${TMP_USE_PCT}% (> 70%)")
fi

# --- 2. Safe scratch cleanup (own user only, >24h, not held open) ---
is_path_open() {
  local target="$1"
  local link_target
  for fd in /proc/[0-9]*/fd/* /proc/[0-9]*/cwd; do
    [ -L "$fd" ] || continue
    link_target=$(readlink "$fd" 2>/dev/null || true)
    case "$link_target" in
      "$target"|"$target"/*) return 0 ;;
    esac
  done
  return 1
}

ME=$(id -un)
FREED_BYTES=0
CLEANED_ITEMS=()

clean_candidates() {
  local p sz
  for p in "$@"; do
    [ -e "$p" ] || continue
    case "$(basename "$p")" in
      node-compile-cache|.bun-*|opencode|.pnpm-store) continue ;;
    esac
    if is_path_open "$p"; then
      continue
    fi
    sz=$(du -sb "$p" 2>/dev/null | awk '{print $1}' || echo 0)
    FREED_BYTES=$((FREED_BYTES + sz))
    CLEANED_ITEMS+=("$p")
    if [ "$DRY_RUN" -eq 0 ]; then
      rm -rf "$p"
    fi
  done
}

mapfile -t TMP_GO < <(find /tmp -maxdepth 1 -user "$ME" \( -name 'go-build*' -o -name 'go-link*' \) -mmin +1440 2>/dev/null || true)
if [ "${#TMP_GO[@]}" -gt 0 ]; then
  clean_candidates "${TMP_GO[@]}"
fi

if [ -d "$HOME/.cache/go-tmp" ]; then
  mapfile -t CACHE_GO < <(find "$HOME/.cache/go-tmp" -mindepth 1 -maxdepth 1 -user "$ME" -mmin +1440 2>/dev/null || true)
  if [ "${#CACHE_GO[@]}" -gt 0 ]; then
    clean_candidates "${CACHE_GO[@]}"
  fi
fi

# Exited qc-* docker containers older than 24h
DOCKER_CLEANED=0
if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
  CUTOFF_EPOCH=$((NOW_EPOCH - 86400))
  while IFS=' ' read -r cid cname; do
    [ -n "$cid" ] || continue
    finished=$(docker inspect --format '{{.State.FinishedAt}}' "$cid" 2>/dev/null || true)
    [ -n "$finished" ] || continue
    fin_epoch=$(date -d "$finished" +%s 2>/dev/null || echo 0)
    if [ "$fin_epoch" -gt 0 ] && [ "$fin_epoch" -lt "$CUTOFF_EPOCH" ]; then
      DOCKER_CLEANED=$((DOCKER_CLEANED + 1))
      CLEANED_ITEMS+=("docker:$cname")
      if [ "$DRY_RUN" -eq 0 ]; then
        docker rm -v "$cid" >/dev/null 2>&1 || true
      fi
    fi
  done < <(docker ps -a --filter "name=^qc-" --filter "status=exited" --format '{{.ID}} {{.Names}}' 2>/dev/null || true)
fi

# --- 3. GitLab deltas ---
IS_FIRST_RUN=0
if [ -f "$STATE_FILE" ]; then
  PREV_STATE=$(cat "$STATE_FILE")
else
  IS_FIRST_RUN=1
  PREV_STATE='{"pipelines":{},"issues":{},"last_note_at":0}'
fi

NEW_PIPELINES='{}'
NEW_ISSUES='{}'

if command -v glab >/dev/null 2>&1 && command -v jq >/dev/null 2>&1; then
  for proj in ${PROJECTS//,/ }; do
    [ -n "$proj" ] || continue
    enc=$(printf %s "$proj" | jq -sRr @uri)
    api="projects/$enc"

    # Default branch failed pipelines
    def_branch=$(glab api "$api" 2>/dev/null | jq -r '.default_branch // "main"' || echo "main")
    pip_json=$(glab api "$api/pipelines?ref=$def_branch&per_page=1" 2>/dev/null || echo '[]')
    pip_id=$(jq -r '.[0].id // empty' <<< "$pip_json")
    pip_status=$(jq -r '.[0].status // empty' <<< "$pip_json")
    if [ -n "$pip_id" ]; then
      NEW_PIPELINES=$(jq --arg p "$proj" --arg id "$pip_id" --arg st "$pip_status" \
        '.[$p] = {id: $id, status: $st}' <<< "$NEW_PIPELINES")
      if [ "$IS_FIRST_RUN" -eq 0 ] && [ "$pip_status" = "failed" ]; then
        prev_st=$(jq -r --arg p "$proj" '.pipelines[$p].status // ""' <<< "$PREV_STATE")
        prev_id=$(jq -r --arg p "$proj" '.pipelines[$p].id // ""' <<< "$PREV_STATE")
        if [ "$prev_st" != "failed" ] || [ "$prev_id" != "$pip_id" ]; then
          DELTAS+=("[$proj] Default-branch ($def_branch) pipeline #$pip_id failed")
        fi
      fi
    fi

    # MRs open > 24h with green pipeline
    mrs_json=$(glab api "$api/merge_requests?state=opened&per_page=50" 2>/dev/null || echo '[]')
    cutoff_iso=$(date -u -d '24 hours ago' +%Y-%m-%dT%H:%M:%SZ)
    while IFS=$'\t' read -r mr_iid mr_title; do
      [ -n "$mr_iid" ] || continue
      DELTAS+=("[$proj] MR !$mr_iid open >24h with green pipeline: $mr_title")
    done < <(jq -r --arg c "$cutoff_iso" \
      '.[] | select(.created_at < $c and .head_pipeline.status == "success") | "\(.iid)\t\(.title)"' <<< "$mrs_json")

    # Issues that changed status since last run
    issues_json=$(glab api "$api/issues?state=all&per_page=100" 2>/dev/null || echo '[]')
    while IFS=$'\t' read -r iss_iid iss_st; do
      [ -n "$iss_iid" ] || continue
      key="$proj#$iss_iid"
      NEW_ISSUES=$(jq --arg k "$key" --arg st "$iss_st" '.[$k] = $st' <<< "$NEW_ISSUES")
      if [ "$IS_FIRST_RUN" -eq 0 ]; then
        prev_iss_st=$(jq -r --arg k "$key" '.issues[$k] // ""' <<< "$PREV_STATE")
        if [ -n "$prev_iss_st" ] && [ "$prev_iss_st" != "$iss_st" ]; then
          DELTAS+=("[$proj] Issue #$iss_iid status changed: $prev_iss_st -> $iss_st")
        elif [ -z "$prev_iss_st" ]; then
          DELTAS+=("[$proj] New issue #$iss_iid ($iss_st)")
        fi
      fi
    done < <(jq -r '.[] | "\(.iid)\t\(.state):\(([.labels[] | select(startswith("status:"))] | join(",")) // "none")"' <<< "$issues_json")
  done
fi

# --- 4. OpenCode DB check (read-only via python3 -I) ---
OPENCODE_STATUS="skipped: opencode.db not found"
OPENCODE_DB="$HOME/.local/share/opencode/opencode.db"
if [ -f "$OPENCODE_DB" ] && command -v python3 >/dev/null 2>&1; then
  OPENCODE_STATUS=$(python3 -I - "$OPENCODE_DB" << 'PYEOF'
import sqlite3, sys, time
db = sys.argv[1]
try:
    conn = sqlite3.connect(f"file:{db}?mode=ro", uri=True)
    cur = conn.cursor()
    cur.execute("SELECT name FROM sqlite_master WHERE type='table' AND name='session_v2'")
    if not cur.fetchone():
        print("skipped: session_v2 table not found")
        sys.exit(0)
    cur.execute("PRAGMA table_info(session_v2)")
    cols = {r[1] for r in cur.fetchall()}
    if "time_updated" not in cols:
        print("skipped: time_updated column not in session_v2")
        sys.exit(0)
    cutoff_ms = int((time.time() - 7200) * 1000)
    cur.execute("SELECT COUNT(*) FROM session_v2 WHERE time_updated >= ?", (cutoff_ms,))
    recent = cur.fetchone()[0]
    print(f"ok ({recent} sessions updated in last 2h)")
except Exception as e:
    print(f"skipped: {e}")
PYEOF
)
fi

# --- 5. Save state & write reports ---
LAST_NOTE_AT=$(jq -r '.last_note_at // 0' <<< "$PREV_STATE")
NEW_NOTE_AT="$LAST_NOTE_AT"

HAS_ALERT=0
if [ "${#WARNINGS[@]}" -gt 0 ] || [ "${#DELTAS[@]}" -gt 0 ]; then
  HAS_ALERT=1
fi

if [ "$HAS_ALERT" -eq 1 ] && [ "$NOTE_ENABLED" = "1" ] && [ "$DRY_RUN" -eq 0 ]; then
  if [ $((NOW_EPOCH - LAST_NOTE_AT)) -ge 21600 ]; then
    NOTE_BODY="Hourly check ($NOW_ISO):"$'\n'
    for w in "${WARNINGS[@]}"; do NOTE_BODY+="- WARNING: $w"$'\n'; done
    for d in "${DELTAS[@]}"; do NOTE_BODY+="- DELTA: $d"$'\n'; done
    if glab issue note 1 -R your-group/your-project -m "$NOTE_BODY" >/dev/null 2>&1; then
      NEW_NOTE_AT="$NOW_EPOCH"
    fi
  fi
fi

if [ "$DRY_RUN" -eq 0 ] || [ "$IS_FIRST_RUN" -eq 1 ]; then
  jq -n --argjson p "$NEW_PIPELINES" --argjson i "$NEW_ISSUES" --argjson n "$NEW_NOTE_AT" \
    '{pipelines: $p, issues: $i, last_note_at: $n}' > "$STATE_FILE.tmp"
  mv "$STATE_FILE.tmp" "$STATE_FILE"
fi

{
  echo "# Factory Hourly Check ($NOW_ISO)"
  echo "- Host: load1m=$LOAD_1M, MemAvailable=${MEM_AVAIL_GIB}GiB, /tmp=${TMP_USE_PCT}%, /dev/shm=${SHM_USE_PCT}%"
  echo "- Cleanup: ${#CLEANED_ITEMS[@]} items, freed=${FREED_BYTES}B (dry_run=$DRY_RUN)"
  echo "- OpenCode: $OPENCODE_STATUS"
  echo "- Warnings (${#WARNINGS[@]}):"
  for w in "${WARNINGS[@]}"; do echo "  - $w"; done
  echo "- Deltas (${#DELTAS[@]}):"
  for d in "${DELTAS[@]}"; do echo "  - $d"; done
} > "$LAST_MD"

echo "$NOW_ISO load=$LOAD_1M mem=${MEM_AVAIL_GIB}GiB tmp=${TMP_USE_PCT}% freed=${FREED_BYTES}B warnings=${#WARNINGS[@]} deltas=${#DELTAS[@]} dry_run=$DRY_RUN" >> "$HISTORY_LOG"

if [ "$HAS_ALERT" -eq 1 ]; then
  cat "$LAST_MD"
fi
