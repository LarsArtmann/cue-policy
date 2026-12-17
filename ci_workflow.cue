package policy

// #CIWorkflow pins the invariants shared by the fleet's continuous
// workflows (ci.yml, nightly-fuzz.yml shapes): least-privilege read-only
// contents permission, exact GOTOOLCHAIN pins wherever a GOTOOLCHAIN env is
// set (the skew-preflight contract from the 2026-10-05..09 nightly crash
// streak), the runner allowlist (ubuntu-latest, the pinned ubuntu-24.04
// x86 lane, ubuntu-24.04-arm for arch-specific native jobs, and
// macos-latest for the cross-platform repos' hosted macOS lane), and
// SHA-pinned actions. runs-on may also be the matrix-driven expression
// form (see #RunnerLabel and the strategy constraint below).
// Trigger sets vary per workflow (push+PR vs schedule+dispatch, with
// fleet-legal path filters) and are only shape-checked here. Top-level env
// beyond GOTOOLCHAIN is fleet-legal and unconstrained. Concurrency is
// deliberately NOT required for CI workflows — encoding that would be new
// fleet policy, and policy schemas only encode rules the fleet has already
// decided.

// #RunnerLabel is the fleet runner allowlist, shared by the literal
// runs-on spelling and matrix-driven values. macos-latest is the hosted
// macOS lane the fleet's cross-platform repos already run (decided with
// monitor365's linux+macos test matrix, 2026-12-17). windows-latest,
// versioned labels (ubuntu-26.04, macos-15, windows-2025) and self-hosted
// pools remain OUT until the fleet decides them.
#RunnerLabel: "ubuntu-latest" | "ubuntu-24.04" | "ubuntu-24.04-arm" | "macos-latest"
#CIWorkflow: {
	name!: string

	on!: {
		push?: {
			branches?: [...string]
			paths?: [...string]
			"paths-ignore"?: [...string]
			tags?: [...string]
			...
		}
		pull_request?: null | {
			branches?: [...string]
			paths?: [...string]
			"paths-ignore"?: [...string]
			...
		}
		schedule?: [...{cron!: string}]
		workflow_dispatch?: _
		...
	}

	// CI workflows never publish: contents stays read. Additional scopes
	// (issues: write for nightly fuzz findings, id-token for OIDC) must be
	// explicit string levels, never implicit.
	permissions!: {
		contents!: "read"
		[string]:  "read" | "write" | "none"
	}

	// The skew-preflight contract: IF a GOTOOLCHAIN env exists anywhere in
	// the workflow, it must be an exact patch pin (goX.Y.Z). Other env
	// keys are fleet-legal and unconstrained.
	env?: {
		GOTOOLCHAIN?: string & =~"^go[0-9]+\\.[0-9]+\\.[0-9]+$"
		...
	}

	jobs!: [string]:
		// A job is a run job (the default lane) or a reusable-call job
		// (job-level `uses` naming a reusable workflow or local action).
		// GitHub's grammar makes the pair mutually exclusive: a call job
		// MUST NOT carry runs-on/steps (the API rejects them), a run job
		// must carry both. Before 2026-11-21 the policy required
		// runs-on/steps unconditionally, making every reusable-call job
		// unsatisfiable — the shape that forced workflow-staging commits
		// fleet-wide through --no-verify (cmdguard SU45/T27).
		{
			// Runner allowlist: the default x86 hosted lane, plus GitHub's
			// arm64 hosted runner for arch-specific jobs that must execute
			// natively (e.g. an aarch64 TCG boot proof: an x86 runner
			// cannot run that suite, and the arm label is free for public
			// repositories; decided in nix-international-telephony's
			// ci.yml check-aarch64 job, 2026-11-10). "ubuntu-24.04" is the
			// pinned x86 lane repositories hold while GitHub migrates
			// ubuntu-latest to Ubuntu 26 (go-sse chose it 2026-10-11; many
			// fleet repos carry the same pin, so excluding it made every
			// pinned workflow unsatisfiable — go-sse buildflow cue-vet
			// reddened on 2026-11-21). "macos-latest" is the hosted macOS
			// lane cross-platform repos run (monitor365, 2026-12-17).
			//
			// Matrix-driven runners are fleet practice (monitor365,
			// BuildFlow, go-finding, go-linter-sdk, go-github-kit,
			// template-CLI, …): CUE cannot evaluate GitHub expressions, so
			// the expression form is admitted ONLY as a scalar
			// matrix.runner / matrix.os reference, and every matrix
			// runner/os value must itself be a #RunnerLabel — the
			// allowlist stays enforced regardless of the YAML spelling.
			"runs-on"!: #RunnerLabel | =~"^\\$\\{\\{ *matrix\\.(runner|os) *\\}\\}$"
			strategy?: {
				matrix?: {
					runner?: [...#RunnerLabel]
					os?: [...#RunnerLabel]
					include?: [...{
						runner?: #RunnerLabel
						os?: #RunnerLabel
						...
					}]
					...
				}
				...
			}
			steps!: [...{
				uses?: string & =~"^(\\./[^@ ]*|[^@ ]+@[0-9a-f]{40}( .*)?)$"
				...
			}]
			// Job-level uses would make this a reusable-call job; the
			// bottom value prunes this branch so the disjunction
			// resolves to the call-job lane instead of staying open.
			uses?: _|_
			...
		} | {
			// GitHub forbids runs-on/steps on call jobs; runs-on is not
			// modeled here, and the steps bottom-discriminator prunes
			// this branch for run jobs.
			uses!:  string
			steps?: _|_
			...
		}
	...
}
