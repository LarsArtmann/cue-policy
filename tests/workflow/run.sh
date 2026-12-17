#!/usr/bin/env bash
# Regression corpus for #CIWorkflow (ci_workflow.cue), driven through
# `cue vet` the same way consumer repos invoke it (from their repo root:
# `cue vet -d '#CIWorkflow' ../cue-policy .github/workflows/ci.yml`).
#
#   conformant/     literal runs-on, matrix-include runners, matrix-list
#                   runners                              -> vet passes
#   nonconformant/  non-allowlisted matrix runner value, expression over
#                   a foreign matrix key, missing permissions
#                                                        -> vet fails, naming it
#
# Run from anywhere: tests/workflow/run.sh. Exits non-zero if any
# expectation is unmet.
set -euo pipefail

here="$(dirname "$(readlink -f "$0")")"
root="$(cd "$here/../.." && pwd)"
failed=0

report() {
	if [ "$1" = ok ]; then echo "PASS  $2"; else echo "FAIL  $2"; failed=1; fi
	[ -z "${3:-}" ] || printf '      %s\n' "$3"
}

vet() {
	(cd "$root" && cue vet -d '#CIWorkflow' . "tests/workflow/$1" 2>&1)
}

# 1. Conformant fixtures: exit 0.
for f in literal.yml matrix-include.yml matrix-list.yml local-action.yml; do
	out="$(vet "conformant/$f")" && rc=0 || rc=$?
	if [ "$rc" -eq 0 ]; then
		report ok "conformant/$f passes"
	else
		report bad "conformant/$f should exit 0, got $rc" "$out"
	fi
done

# 2. Non-conformant fixtures: non-zero exit AND the message names the cause.
expect_fail() {
	fixture="$1"; needle="$2"
	out="$(vet "nonconformant/$fixture")" && rc=0 || rc=$?
	if [ "$rc" -ne 0 ] && grep -q "$needle" <<<"$out"; then
		report ok "nonconformant/$fixture fails, naming $needle"
	else
		report bad "nonconformant/$fixture should fail naming $needle, got exit $rc" "$out"
	fi
}

expect_fail bad-matrix-value.yml "windows-latest"
expect_fail foreign-expression.yml 'matrix.env'
expect_fail missing-permissions.yml "permissions"
expect_fail remote-unpinned.yml "actions/checkout@v4"

exit "$failed"
