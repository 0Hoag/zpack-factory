#!/usr/bin/env bash
# Copies templates/ into a repository worktree. Never overwrites: when a file exists, the template
# is written beside it as <file>.factory for you to merge by hand. Lists the placeholders left.
#
#   apply.sh <worktree> [--with-scripts]   # --with-scripts also copies scripts/ to scripts/factory/
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
dest="${1:?usage: apply.sh <worktree> [--with-scripts]}"
[ -d "$dest/.git" ] || [ -f "$dest/.git" ] || { echo "error: $dest is not a git checkout" >&2; exit 2; }
dest=$(cd "$dest" && pwd -P)   # absolute, before the cd below: a relative path would otherwise be written under templates/
case "$dest" in "$here"*) echo "error: refusing to apply into the kit itself" >&2; exit 2 ;; esac

cd "$here/templates"
find . -type f | sort | while read -r f; do
  t="$dest/${f#./}"; mkdir -p "$(dirname "$t")"
  if [ -e "$t" ]; then cp "$f" "$t.factory"; echo "exists, wrote ${t#"$dest"/}.factory"
  else cp "$f" "$t"; echo "created ${t#"$dest"/}"; fi
done
[ -e "$dest/.factory.env" ] || { cp "$here/factory.env.example" "$dest/.factory.env"; echo "created .factory.env (edit it)"; }

if [ "${2:-}" = "--with-scripts" ]; then
  mkdir -p "$dest/scripts/factory"; cp "$here"/scripts/*.sh "$dest/scripts/factory/"
  rm -f "$dest/scripts/factory/apply.sh"; echo "copied scripts to scripts/factory/"
fi

echo; echo "placeholders left to fill:"
grep -rnoE '\{\{[^}]*\}\}' "$dest" --include='*.md' --include='*.factory' 2>/dev/null \
  | sed "s#^$dest/##" | sort -u | head -60 || true
