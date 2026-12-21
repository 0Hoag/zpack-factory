#!/usr/bin/env bash
# Install the zpack-factory skills for Claude Code or OpenCode.
#   ./install.sh                      link into ~/.claude/skills
#   ./install.sh --target DIR         another skills directory, e.g. ~/.config/opencode/skills
#   ./install.sh --copy               copy instead of link
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
target="${HOME}/.claude/skills"
mode=link

while [ $# -gt 0 ]; do
  case "$1" in
    --target) target="${2:?--target needs a directory}"; shift 2 ;;
    --copy)   mode=copy; shift ;;
    -h|--help) sed -n '2,5p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

mkdir -p "$target"
n=0
for s in "$here"/coke/skills/*/; do
  [ -f "$s/SKILL.md" ] || continue
  name="$(basename "$s")"
  dest="$target/$name"
  if [ -e "$dest" ] && [ ! -L "$dest" ]; then
    echo "skip $name: $dest exists and is not a link" >&2
    continue
  fi
  rm -f "$dest"
  if [ "$mode" = copy ]; then cp -R "${s%/}" "$dest"; else ln -s "${s%/}" "$dest"; fi
  n=$((n + 1))
done
echo "installed $n skills into $target ($mode)"
echo "scripts: set ZPACK_FACTORY=$here so skills can find $here/coke/scripts"
