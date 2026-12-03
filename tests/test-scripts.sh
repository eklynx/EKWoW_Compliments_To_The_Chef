#!/usr/bin/env bash
# Tests for scripts/set-interface.sh and scripts/bump-version.sh.
# Each test names the requirement it covers in docs/SPEC-release-automation.md.
# Usage: tests/test-scripts.sh   (uses mktemp; honours TMPDIR)
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SET="$ROOT/scripts/set-interface.sh"
BUMP="$ROOT/scripts/bump-version.sh"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

pass=0; fail=0
ok()   { pass=$((pass+1)); echo "ok   - $1"; }
nok()  { fail=$((fail+1)); echo "FAIL - $1"; }
check(){ if [ "$2" = "$3" ]; then ok "$1"; else nok "$1 (expected '$3', got '$2')"; fi; }

fresh_toc() {
  cat > "$WORK/t.toc" <<'EOF'
## Interface: 120105
## Title: Compliments to the Chef
## Title-koKR: 요리사에게 찬사를
## Version: 1.0.5
## X-Wago-ID: rNkyg4Ka

main.lua
EOF
  export TOC_FILE="$WORK/t.toc"
}
field() { grep -m1 "^## $1:" "$TOC_FILE" | sed -E "s/^## $1:[[:space:]]*//"; }

# --- set-interface ---
fresh_toc
out="$("$SET" 120200)"; rc=$?
check "REQ-IF-1 sets interface"            "$(field Interface)" "120200"
check "REQ-IF-1 prints new value, rc=0"    "$out:$rc" "120200:0"
check "REQ-IF-2 leaves other lines intact" "$(field Version)|$(field Title-koKR)" "1.0.5|요리사에게 찬사를"
check "REQ-IF-2 line count preserved"      "$(wc -l < "$TOC_FILE" | tr -d ' ')" "7"

fresh_toc; before="$(cat "$TOC_FILE")"
out="$("$SET" 120105)"; rc=$?
check "REQ-IF-3 idempotent when unchanged" "$out:$rc:$([ "$(cat "$TOC_FILE")" = "$before" ] && echo same)" "120105:0:same"

for bad in "" abc 1201 1234567 "12 0105" "-120105"; do
  fresh_toc; before="$(cat "$TOC_FILE")"
  "$SET" "$bad" >/dev/null 2>&1; rc=$?
  check "REQ-IF-4 rejects '$bad' and leaves file" "$rc:$([ "$(cat "$TOC_FILE")" = "$before" ] && echo same)" "1:same"
done
fresh_toc; "$SET" >/dev/null 2>&1; check "REQ-IF-4 rejects no args" "$?" "1"

printf '## Version: 1.0.0\n' > "$WORK/noif.toc"; TOC_FILE="$WORK/noif.toc" "$SET" 120105 >/dev/null 2>&1
check "REQ-IF-5 errors when no Interface line" "$?" "1"
TOC_FILE="$WORK/missing.toc" "$SET" 120105 >/dev/null 2>&1
check "REQ-IF-5 errors when TOC missing" "$?" "1"

# --- bump-version ---
fresh_toc; out="$("$BUMP" patch)"
check "REQ-VER-1 patch 1.0.5->1.0.6 (stdout)" "$out" "1.0.6"
check "REQ-VER-1 patch written to TOC"        "$(field Version)" "1.0.6"
check "REQ-VER-4 other lines untouched"       "$(field Interface)|$(field Title-koKR)" "120105|요리사에게 찬사를"

fresh_toc; check "REQ-VER-2 minor 1.0.5->1.1.0" "$("$BUMP" minor)" "1.1.0"
fresh_toc; "$BUMP" minor >/dev/null; check "REQ-VER-2 minor written" "$(field Version)" "1.1.0"
fresh_toc; check "REQ-VER-3 major 1.0.5->2.0.0" "$("$BUMP" major)" "2.0.0"
fresh_toc; sed -i.bak 's/1\.0\.5/1.9.9/' "$TOC_FILE"; check "REQ-VER-1 no carry on patch 9->10" "$("$BUMP" patch)" "1.9.10"

fresh_toc; before="$(cat "$TOC_FILE")"
"$BUMP" huge >/dev/null 2>&1; rc=$?
check "REQ-VER-5 rejects bad bump type, file untouched" "$rc:$([ "$(cat "$TOC_FILE")" = "$before" ] && echo same)" "1:same"
"$BUMP" >/dev/null 2>&1; check "REQ-VER-5 rejects no args" "$?" "1"

for badv in "1.0" "1.0.5-beta" "v1.0.5" "1.0.x"; do
  fresh_toc; sed -i.bak "s/^## Version:.*/## Version: $badv/" "$TOC_FILE"; before="$(cat "$TOC_FILE")"
  "$BUMP" patch >/dev/null 2>&1; rc=$?
  check "REQ-VER-6 rejects version '$badv'" "$rc:$([ "$(cat "$TOC_FILE")" = "$before" ] && echo same)" "1:same"
done
printf '## Interface: 120105\n' > "$WORK/nover.toc"; TOC_FILE="$WORK/nover.toc" "$BUMP" patch >/dev/null 2>&1
check "REQ-VER-6 errors when no Version line" "$?" "1"

# --- real TOC sanity (read-only copy) ---
cp "$ROOT"/*.toc "$WORK/real.toc"
v="$(TOC_FILE="$WORK/real.toc" "$BUMP" patch)"
check "REQ-VER-7 real TOC bumps to X.Y.Z" "$([[ "$v" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] && echo yes)" "yes"

echo; echo "passed=$pass failed=$fail"
[ "$fail" -eq 0 ]
