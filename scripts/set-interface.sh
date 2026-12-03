#!/usr/bin/env bash
# SOURCE OF TRUTH (AI agents: read this header before touching TOC interface logic).
# Spec: docs/SPEC-release-automation.md  (REQ-IF-*)
#
# Usage:   scripts/set-interface.sh <interface-number>
# Env:     TOC_FILE  path to the .toc (default: the single *.toc in the repo root)
#
# Happy path:
#   Rewrites the "## Interface:" line to the given number. Prints the new
#   value to stdout, exit 0. If the value is already current, prints it and
#   exits 0 without modifying the file.
# Error cases (message on stderr, exit 1, file untouched):
#   - missing/!=1 arguments, or number not matching ^[0-9]{5,6}$
#   - TOC not found, or more than one *.toc and TOC_FILE unset
#   - TOC has no "## Interface:" line
set -euo pipefail

die() { echo "set-interface: $*" >&2; exit 1; }

[ $# -eq 1 ] || die "usage: set-interface.sh <interface-number>"
new="$1"
[[ "$new" =~ ^[0-9]{5,6}$ ]] || die "invalid interface number '$new' (expected 5-6 digits, e.g. 120105)"

toc="${TOC_FILE:-}"
if [ -z "$toc" ]; then
  shopt -s nullglob
  tocs=(./*.toc)
  [ ${#tocs[@]} -eq 1 ] || die "expected exactly one .toc in $(pwd), found ${#tocs[@]}; set TOC_FILE"
  toc="${tocs[0]}"
fi
[ -f "$toc" ] || die "TOC not found: $toc"
grep -q '^## Interface:' "$toc" || die "no '## Interface:' line in $toc"

tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT
awk -v n="$new" '/^## Interface:/ && !done { print "## Interface: " n; done=1; next } { print }' "$toc" > "$tmp"
cat "$tmp" > "$toc"   # preserve file mode/ownership
echo "$new"
