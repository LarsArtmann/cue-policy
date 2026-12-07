package policy

import (
	"list"
	"strings"
)

// #brandFileName is the fleet's allowed set of file names in assets/brand/
// (see #Brand): the required mark, the three optional lockups, and the
// optional raster of the mark. The layout is the contract: there is no
// manifest file, so a name outside this set is convention drift that
// downstream consumers cannot resolve.
#brandFileName: "mark.svg" | "logo.svg" | "logo-dark.svg" | "logo-light.svg" | "mark.png"

// #Brand pins the fleet's project-logo convention (owner decision
// 2026-12-07): a project that has a logo declares its brand assets in one
// fixed directory, assets/brand/ at the repo root, under fixed file names
// (the allowed set is #brandFileName). There is deliberately no manifest
// file: the layout is self-describing by file presence.
//
//   mark.svg        REQUIRED. Square emblem, the one source for dashboard
//                   tiles and favicons.
//   logo.svg        optional. Wordmark lockup.
//   logo-dark.svg   optional. Lockup for dark backgrounds.
//   logo-light.svg  optional. Lockup for light backgrounds.
//   mark.png        optional. Raster of the mark.
//
// Two invariants, both about file presence and naming only. First,
// mark.svg MUST be present: it is what tiles and favicons fall back to.
// Second, every other file MUST be from the allowed set: an unknown name
// (banner-final-v2.png, README.md, a tokens file) fails vet, naming the
// file.
//
// Deliberately NOT checked here:
//
//   - File content. CUE is weak at parsing SVG. The structural SVG checks
//     (square viewBox, parseable XML) live in the consumer, overview's
//     brand enricher, not in this schema.
//   - An ABSENT assets/brand/ directory. The policy applies only to
//     projects that opt in by creating the directory; a project with no
//     logo is brand level "none", a separate reportable state, not a
//     violation. scripts/brand-vet.sh owns that branch: it prints the
//     level and exits 0 without running cue.
//
// Input shape: CUE cannot list a directory, so the vet takes a JSON
// listing of the directory's regular file names, generated at vet time by
// scripts/brand-vet.sh and never committed (a committed listing could
// drift from the directory it describes):
//
//   {"present": true, "files": ["logo.svg", "mark.svg"]}
//
// Subdirectories and symlinks are not listed, so they are not vetted.
#Brand: {
	// The directory exists. scripts/brand-vet.sh skips the vet when it
	// does not, so every listing it produces states this explicitly.
	present!: true

	// Regular file names directly inside assets/brand/, sorted. Only names
	// from #brandFileName; anything else fails vet naming the file.
	files!: [...#brandFileName]

	// Invariant 1: the required names absent from the listing, joined into
	// one string that must stay empty. A listing without mark.svg fails
	// vet, and cue's conflict message names the missing file.
	_missingRequired: strings.Join([for f in ["mark.svg"] if !list.Contains(files, f) {f}], ", ") & ""

	...
}
