#!/usr/bin/env bash
# Regression corpus for #Brand (brand.cue), driven through the consumer
# entry point scripts/brand-vet.sh:
#
#   conformant/     assets/brand with mark.svg + logo.svg   -> vet passes
#   nonconformant/  assets/brand with an unknown file       -> vet fails, naming it
#   absent/         repo root without assets/brand          -> level none, exit 0
#
# Run from anywhere: tests/brand/run.sh. Exits non-zero if any expectation
# is unmet.
set -euo pipefail

here="$(dirname "$(readlink -f "$0")")"
vet="$here/../../scripts/brand-vet.sh"
failed=0

report() {
	if [ "$1" = ok ]; then echo "PASS  $2"; else echo "FAIL  $2"; failed=1; fi
	[ -z "${3:-}" ] || printf '      %s\n' "$3"
}

# 1. Conformant fixture: exit 0.
out="$("$vet" "$here/conformant" 2>&1)" && rc=0 || rc=$?
if [ "$rc" -eq 0 ]; then
	report ok "conformant fixture passes"
else
	report bad "conformant fixture should exit 0, got $rc" "$out"
fi

# 2. Non-conformant fixture: non-zero exit AND the message names the file.
out="$("$vet" "$here/nonconformant" 2>&1)" && rc=0 || rc=$?
if [ "$rc" -ne 0 ] && grep -q 'banner-final-v2.png' <<<"$out"; then
	report ok "non-conformant fixture fails, naming banner-final-v2.png"
else
	report bad "non-conformant fixture should fail naming banner-final-v2.png, got exit $rc" "$out"
fi

# 3. Absent fixture: exit 0 AND the level-none state is reported.
out="$("$vet" "$here/absent" 2>&1)" && rc=0 || rc=$?
if [ "$rc" -eq 0 ] && grep -q 'level none' <<<"$out"; then
	report ok "absent fixture skips (level none), exit 0"
else
	report bad "absent fixture should exit 0 reporting level none, got exit $rc" "$out"
fi

exit "$failed"
