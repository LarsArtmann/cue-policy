# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/), and
this project adheres to [Semantic Versioning](https://semver.org/). No
releases are tagged yet; everything below is unreleased.

## [Unreleased]

### Changed

- `#CIWorkflow` and `#ReleaseWorkflow` now admit repo-local composite
  actions in `uses`: the pin bound accepts `./path/to/action` (no `@ref`)
  beside the existing `owner@<sha40>` form. A local action is versioned
  with the consumer repo itself, so pinning does not apply; unpinned
  REMOTE actions (`actions/checkout@v4`) keep failing. BuildFlow's
  `ci.yml`/`release.yml` (`./.github/actions/configure-private-access`)
  were the first consumers to need this. Fixtures: conformant
  `local-action.yml`, nonconformant `remote-unpinned.yml`.

### Fixed

- `#CIWorkflow` now admits matrix-driven runners: `runs-on` may be the
  scalar expression `${{ matrix.runner }}` / `${{ matrix.os }}`, and every
  matrix `runner`/`os` value (list or `include` entries) must itself be a
  `#RunnerLabel` — the allowlist stays enforced regardless of the YAML
  spelling. Ten+ fleet repos already use the expression form (monitor365,
  BuildFlow, go-finding, go-linter-sdk, go-github-kit, template-CLI, …),
  which the fleet's own doctrine treats as fleet-legal reality ("schemas
  must pass fleet-legal constructs through, never reject them").
  `macos-latest` joins the allowlist as the hosted macOS lane
  cross-platform repos run (decided with monitor365's linux+macos test
  matrix, 2026-12-17; macOS hosted minutes bill at a 10x multiplier, so
  the label is a deliberate admission, recorded here). `windows-latest`,
  versioned labels (ubuntu-26.04, macos-15, windows-2025) and self-hosted
  pools remain out until the fleet decides them. Ships with a regression
  corpus `tests/workflow/run.sh` (literal / matrix-include /
  matrix-list pass; non-allowlisted matrix value, expression over a
  foreign matrix key, and missing permissions fail naming the cause) —
  the workflow schema previously had no fixtures, which is how this
  production-incident class shipped unverified.

### Fixed

- `#CIWorkflow`'s runner allowlist admitted `ubuntu-latest` and
  `ubuntu-24.04-arm` but not the pinned `ubuntu-24.04` x86 lane, so every
  fleet repo holding that pin (go-sse, crush-daily, go-paperless, …) was
  unsatisfiable under `cue vet` — reported as `conflicting values` at the
  `runs-on` field. The label is now allowed; it is the deliberate hedge
  while GitHub migrates `ubuntu-latest` to Ubuntu 26.

### Added

- `#Brand` schema (fleet convention decided 2026-12-07) pinning the
  `assets/brand/` project-logo layout: `mark.svg` required, every other
  file from the allowed set (`logo.svg`, `logo-dark.svg`, `logo-light.svg`,
  `mark.png`), no manifest. File content stays with `overview`'s brand
  enricher. Ships with `scripts/brand-vet.sh`, the consumer entry point
  (lists the directory, vets the listing against `#Brand`, exits 0 for a
  repo without `assets/brand/`: brand level none) and a regression corpus
  `tests/brand/` with `run.sh` (conformant passes, non-conformant fails
  naming the file, absent exits 0).
- `#ReleaseWorkflow` schema pinning the fleet's release.yml invariants:
  tag-or-dispatch triggering, `contents: write` permission floor, a REQUIRED
  concurrency guard, env pin formats, SHA-pinned actions, `ubuntu-latest`
  runner (`release_workflow.cue`).
- `#CIWorkflow` schema pinning the continuous-workflow invariants:
  `contents: read`, exact `GOTOOLCHAIN` pin whenever present, runner
  allowlist, SHA-pinned actions (`ci_workflow.cue`).
- Decision-record docs in `docs/`: the adoption memo (ADR: CUE adopted in
  exactly one lane — external `cue vet`, complementing actionlint), the
  CUE-vs-actionlint delta matrix, and the rollout wave-1 record.
- Pin-watching protocol in the README; meta inventory registration
  (`.config/metadata.yaml`).
- BuildFlow-managed `.gitignore` block, dprint formatting config, and a
  `SECURITY.md` private-disclosure policy.
- MIT license.
- Living documentation set: `AGENTS.md`, `FEATURES.md`, `TODO_LIST.md`,
  `ROADMAP.md`, this changelog, and `docs/DOMAIN_LANGUAGE.md`.

### Fixed

- Generalized both schemas from wave-1 rollout evidence: opened trigger
  shapes (dispatch with inputs, path filters, `pull_request: null`), turned
  env pins into format-checks-when-present, and admitted `id-token`
  permissions and glob-style tag patterns — fleet-legal constructs the pilot
  schemas wrongly rejected.
- `#CIWorkflow` runner allowlist now admits `ubuntu-24.04-arm` for
  arch-specific jobs that must execute natively on arm64.
- README consumer invocation: the schema selector needs `-d`; the previously
  documented `cue vet -c '#ReleaseWorkflow' <file>` form fails on cue
  v0.17.1.
