# shellcheck shell=bash
# Shared helpers for the @factory scripts. Sourced, not run.
# Reads .factory.env (FACTORY_ENV, else ./.factory.env), checks tools, scopes every glab call.

set -euo pipefail

die() { echo "error: $*" >&2; exit 2; }

for t in glab jq; do command -v "$t" >/dev/null || die "$t not found"; done

FACTORY_ENV="${FACTORY_ENV:-./.factory.env}"
[ -f "$FACTORY_ENV" ] || die "no settings file: $FACTORY_ENV (copy factory.env.example)"
# shellcheck disable=SC1090
. "$FACTORY_ENV"

: "${GITLAB_PROJECT:?set GITLAB_PROJECT in $FACTORY_ENV}"
: "${STATUS_LABELS:?set STATUS_LABELS in $FACTORY_ENV}"
: "${STATUS_PREFIX:?set STATUS_PREFIX in $FACTORY_ENV}"
BASE_BRANCH="${BASE_BRANCH:-main}"
DEFAULT_BRANCH="${DEFAULT_BRANCH:-$BASE_BRANCH}"
PRIORITY_LABELS="${PRIORITY_LABELS:-}"
AREA_PREFIX="${AREA_PREFIX:-}"
AREA_LABELS="${AREA_LABELS:-}"
HANDOFF_LABEL="${HANDOFF_LABEL:-handoff}"
STATUS_OPEN_ONLY="${STATUS_OPEN_ONLY:-}"
STATUS_BLOCKED_KEY="${STATUS_BLOCKED_KEY:-blocked}"

# URL-encoded project path for glab api.
PROJECT_ENC=$(printf %s "$GITLAB_PROJECT" | jq -sRr @uri)
# shellcheck disable=SC2034  # used by the scripts that source this file
API="projects/$PROJECT_ENC"

# status_label <key>  -> label (may be empty for a "close only" key); fails on an unknown key.
status_label() {
  local pair
  for pair in $STATUS_LABELS; do
    if [ "${pair%%=*}" = "$1" ]; then printf %s "${pair#*=}"; return 0; fi
  done
  return 1
}
status_keys() { local p; for p in $STATUS_LABELS; do printf '%s ' "${p%%=*}"; done; }

# api_all <path-with-query>  -> one JSON array over every page.
api_all() {
  local page=1 out='[]' chunk sep='?'
  case "$1" in *\?*) sep='&' ;; esac
  while :; do
    chunk=$(glab api "$1${sep}per_page=100&page=$page")
    [ "$(jq length <<<"$chunk")" -gt 0 ] || break
    out=$(jq -s 'add' <(printf %s "$out") <(printf %s "$chunk"))
    [ "$(jq length <<<"$chunk")" -lt 100 ] && break
    page=$((page + 1))
  done
  printf %s "$out"
}
