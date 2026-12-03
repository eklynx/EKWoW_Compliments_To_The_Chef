#!/usr/bin/env bash
# SOURCE OF TRUTH (AI agents: read this header before touching TOC version logic).
# Spec: docs/SPEC-release-automation.md  (REQ-VER-*)
#
# Usage:   scripts/bump-version.sh <patch|minor|major>
# Env:     TOC_FILE  path to the .toc (default: the single *.toc in the repo root)
#
# Happy path:
#   Reads "## Version: X.Y.Z", increments per the bump type (minor resets
#   patch; major resets minor+patch), writes it back and prints ONLY the new
#   version to stdout (so callers can do VERSION=$(bump-version.sh patch)).
# Error cases (message on stderr, exit 1, file untouched):
#   - bump type not patch|minor|major, or wrong argument count
#   - TOC not found / ambiguous, or no "## Version:" line
#   - current version not strictly X.Y.Z (digits only)
set -euo pipefail

die() { echo "bump-version: $*" >&2; exit 1; }

[ $# -eq 1 ] || die "usage: bump-version.sh <patch|minor|major>"
bump="$1"
case "$bump" in patch|minor|major) ;; *) die "invalid bump type '$bump' (patch|minor|major)";; esac

toc="${TOC_FILE:-}"
if [ -z "$toc" ]; then
  shopt -s nullglob
  tocs=(./*.toc)
  [ ${#tocs[@]} -eq 1 ] || die "expected exactly one .toc in $(pwd), found ${#tocs[@]}; set TOC_FILE"
  toc="${tocs[0]}"
fi
[ -f "$toc" ] || die "TOC not found: $toc"

line="$(grep -m1 '^## Version:' "$toc" || true)"
[ -n "$line" ] || die "no '## Version:' line in $toc"
cur="$(printf '%s' "$line" | sed -E 's/^## Version:[[:space:]]*//; s/[[:space:]]+$//')"
[[ "$cur" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]] || die "current version '$cur' is not X.Y.Z"
major="${BASH_REMATCH[1]}"; minor="${BASH_REMATCH[2]}"; patch="${BASH_REMATCH[3]}"

case "$bump" in
  patch) patch=$((patch + 1)) ;;
  minor) minor=$((minor + 1)); patch=0 ;;
  major) major=$((major + 1)); minor=0; patch=0 ;;
esac
new="$major.$minor.$patch"

tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT
awk -v v="$new" '/^## Version:/ && !done { print "## Version: " v; done=1; next } { print }' "$toc" > "$tmp"
cat "$tmp" > "$toc"
echo "$new"
