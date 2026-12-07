# cue-policy

Central CUE policy module for the LarsArtmann fleet: machine-checked schemas
for the data files every repo repeats by hand, starting with GitHub workflow
invariants that `actionlint` cannot see.

## What lives here

CUE schemas (`#ReleaseWorkflow`, `#CIWorkflow`, …) encoding the fleet's
written release and CI invariants — the rules currently kept by humans
reading `docs/RELEASE.md` — so `cue vet` can fail a run the moment a
workflow file drifts from them.

Repos consume the policies with an external `cue vet` invocation (CUE is a
tool here, never a Go dependency — the fleet's Go validation lanes stay
govalid/Huma/go-faster-yaml per `how-to-golang` policy; the depguard
allowlists are untouched).

## Canonical doc home

Everything about these schemas — invariants, rationale, adoption status —
is documented HERE, in this repository. Consumer repos link in; they do not
fork copies of the rules. A fleet rule with two doc homes is a split brain.

## Status

Adopted (2026-11-02): the [adoption memo](docs/2026-11-02_adoption-memo.md)
decided CUE serves the fleet in exactly one lane — external `cue vet` policy
schemas, complementing actionlint, never replacing it (evidence:
[delta matrix](docs/2026-11-02_cue-vs-actionlint-delta-matrix.md)). Both
schemas are live: `#ReleaseWorkflow` and `#CIWorkflow`. Rollout
[wave 1](docs/2026-11-02_rollout-wave-1.md) vetted three repos read-only and
found one consistent defect class fleet-wide: missing release concurrency
guards. Research provenance: httputil
`docs/status/2026-11-02_04-56_cue-research-and-adoption-decision.md`.

## Usage

```bash
cue version                       # nixpkgs pin: cue 0.17.1
cue vet -c .                      # self-check: the policies unify cleanly

# consumer-side, from a repo with this one checked out at ./cue-policy:
cue vet -d '#ReleaseWorkflow|#CIWorkflow' ./cue-policy .github/workflows/<wf>.yml

# brand assets are a directory listing, not a data file: use the helper
# script (see "Brand assets (#Brand)" below)
./cue-policy/scripts/brand-vet.sh
```

The consumer line is the exact CI invocation shape wave 1 ran. cue converts
the YAML itself — the `on:` key parses as the string `"on"`, so there is no
YAML 1.1 bool-true mangling to work around.

## Brand assets (`#Brand`)

Fleet convention (decided 2026-12-07): a project that has a logo declares
its brand assets in one fixed directory, `assets/brand/` at the repo root.
There is deliberately no manifest file; the layout is self-describing by
file presence.

| File             | Required | Role                                                           |
| ---------------- | -------- | -------------------------------------------------------------- |
| `mark.svg`       | yes      | Square emblem, the one source for dashboard tiles and favicons |
| `logo.svg`       | no       | Wordmark lockup                                                |
| `logo-dark.svg`  | no       | Lockup for dark backgrounds                                    |
| `logo-light.svg` | no       | Lockup for light backgrounds                                   |
| `mark.png`       | no       | Raster of the mark                                             |

`#Brand` (`brand.cue`) encodes exactly two rules: `mark.svg` must be
present, and every other file must be from the set above (an unknown file
such as `banner-final-v2.png` fails vet, naming the file). File content is
out of scope: the structural SVG checks (square viewBox, parseable XML)
live in the consumer, `overview`'s brand enricher, not in CUE.

CUE cannot list a directory, so the vet input is a JSON listing of the
directory's file names
(`{"present": true, "files": ["logo.svg", "mark.svg"]}`) generated at vet
time and never committed, so it cannot drift from the directory it
describes. `scripts/brand-vet.sh` does both steps (list the directory, then
vet the listing on stdin with `cue vet -d '#Brand' . json: -`, run from
inside this module; `json:` forces the stdin interpreter, which `-d`
requires):

```bash
# consumer-side, from a repo with this one checked out at ./cue-policy:
./cue-policy/scripts/brand-vet.sh              # vets ./assets/brand
./cue-policy/scripts/brand-vet.sh <repo-root>  # explicit repo root
```

A repo WITHOUT `assets/brand/` has not opted in: that is brand level
"none", a separate reportable state, not a violation. The script prints
`brand: no assets/brand (level none)` and exits 0 without running cue.
Only regular files directly inside the directory are listed, so
subdirectories and symlinks are not vetted.

Regression corpus: `tests/brand/run.sh` (conformant passes, non-conformant
fails naming the file, absent exits 0).

## Pin watching

Two pins must agree, and both need periodic re-checks (nixpkgs can move,
CUE is pre-1.0 and may churn between minors):

```bash
nix eval --raw nixpkgs#cue.version        # the nixpkgs pin (0.17.1 as of 2026-11-02)
cue version                                # the installed binary
```

A nixpkgs-built cue binary may report `version (devel)` — the nix derivation
is the pin, not the binary string.

- When CUE ships a new minor (v0.18+), re-run the self-check
  (`cue vet -c .`) and the httputil vet invocations before bumping any
  consumer pin — schemas may need `cue fmt` or constraint updates.
- When nixpkgs updates the package, confirm the version still vets the
  fleet schemas clean, then record the new pin here and in the consumer
  repos' CI (`go install cuelang.org/go/cmd/cue@vX.Y.Z` + the checkout SHA).
- Consumer CI pins TWO things independently: the cue tool version and this
  repo's commit SHA. A schema change without a consumer SHA bump silently
  enforces the old policy forever; a tool bump without a schema check can
  enforce the wrong one.
