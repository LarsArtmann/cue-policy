#!/usr/bin/env bash
# Vets a repo's assets/brand/ directory against the #Brand policy
# (brand.cue): mark.svg must exist, and every other file must be from the
# fleet's allowed set.
#
# Usage, from a consumer repo with this one checked out at ./cue-policy:
#   ./cue-policy/scripts/brand-vet.sh [repo-root]      # default: current dir
#
# CUE cannot list a directory, so this script produces the input that
# #Brand vets: {"present": true, "files": [...]} holding the names of the
# regular files directly in <repo-root>/assets/brand, sorted. The listing
# is generated at vet time and never committed, so it cannot drift from
# the directory it describes.
#
# Exit codes:
#   0  the listing conforms, OR assets/brand does not exist (not a
#      violation: the policy applies only to projects that opt in by
#      creating the directory; no directory means brand level "none")
#   1  cue rejected the listing (its message is printed), or assets/brand
#      exists but is not a directory
#
# Not listed, therefore not vetted: subdirectories and symlinks. Content
# is never read: the structural SVG checks (square viewBox, parseable XML)
# live in overview's brand enricher, not in the policy.
set -euo pipefail

root="${1:-.}"
dir="$root/assets/brand"
policy="$(dirname "$(dirname "$(readlink -f "$0")")")"

if [ ! -d "$dir" ]; then
	if [ -e "$dir" ]; then
		echo "brand: assets/brand exists but is not a directory" >&2
		exit 1
	fi
	echo "brand: no assets/brand (level none)"
	exit 0
fi

# The -R -s split form is deliberate: it is accepted by both jq and gojq,
# where `jq -Rn '[inputs]'` is jq-only. `json: -` is stdin with the
# interpreter forced: with -d, cue insists on non-CUE input, and a bare
# `-` counts as CUE. cue runs from inside the module with `.` as the
# package: given the absolute path instead, it is rejected as a
# non-canonical import path whenever the checkout sits above the cwd.
find "$dir" -maxdepth 1 -type f -printf '%f\n' | LC_ALL=C sort \
	| jq -R -s 'split("\n")[:-1] | {present: true, files: .}' \
	| (cd "$policy" && cue vet -d '#Brand' . json: -)

echo "brand: assets/brand conforms to #Brand"
