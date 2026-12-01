# Autonomous Quality Workflow

AQW provides modular instructions for Codex sessions. Codex detects the repository stack, loads every applicable profile, selects a risk level, implements, verifies, reviews adversarially, and reports evidence.

## Policy loading order

1. `policies/base-quality-policy.md` and `policies/execution-policy.md`
2. Every matching file in `profiles/` (multi-stack repositories load multiple profiles)
3. Repository `AGENTS.md`
4. Repository `QUALITY.md` in PROJECT, or linked private `QUALITY.local.md` in LOCAL_COLLABORATOR

Repository rules may add controls or document a justified, explicit adjustment. They must not silently weaken global security or quality requirements. A deviation records the reason, scope, owner if known, and follow-up; until resolved, report the affected gate as `PARTIAL` or `FAIL`, never `PASS`.

## Operation modes and setup discovery

Use the single global `$quality-bootstrap` skill for both modes. Announce the selected mode before mutations.

- **PROJECT**: owned new projects or explicit team/shared quality adoption. QUALITY.md, scoped CI, dependencies, locks, configs, tests and launchers may be versioned in the repository according to the existing legacy/new-project workflow.
- **LOCAL_COLLABORATOR**: external/shared projects, collaborator work, or explicit private quality without uploading configuration. Infrastructure belongs in `<Codex home>/quality-projects/<repository-id>/`. Resolve Codex home from `CODEX_HOME` when set, otherwise the user's `.codex` directory (`%USERPROFILE%\.codex` on Windows, `~/.codex` on Unix-like systems). Application manifests/configs, repository AGENTS.md/QUALITY.md/.gitignore and CI remain read-only for private setup. Product code/tests may change only when separately requested.

Explicit user intent overrides discovered setup; contradictory mutation requirements require clarification. For routine work, first inspect repository QUALITY.md: if present discover PROJECT. Otherwise locate verified metadata.json plus QUALITY.local.md under quality-projects: discover LOCAL_COLLABORATOR and read both. If neither exists, bootstrap is not initialized; still apply general quality policy to authorized work without automatically installing infrastructure. Existing setup discovery alone is not authorization to install/modify anything. Do not silently choose PROJECT for an ambiguous existing/shared repository.

Local identities prefer sanitized owner__repo, with canonical remote host/identity in metadata and a stable hash suffix for collisions. Remote-less identities use local__name__stable-hash of the canonical root. A moved repository can be rebound only after identity verification. Keep metadata free of credentials and .env contents. Record command mappings for `quality fast`, `quality normal`, `quality deep` in metadata/QUALITY.local.md and resolve them before execution.

An excluded untracked `.codex-quality-local/` is a fallback only when external execution is technically impractical. Use the actual Git info/exclude path, preserve prior exclusions and user files, and never edit .gitignore or use skip-worktree/assume-unchanged to conceal tracked changes. Required private reports, locks, environments and additional infrastructure tests stay outside the tracked project.

Local policy order is base policy -> matching profiles -> existing repository AGENTS.md -> private QUALITY.local.md. Personal verification policy does not override legitimate repository functionality. Global tool recommendations select controls, while the selected mode determines their storage.

**Test ownership:** private gate/scanner/fingerprint tests are quality infrastructure. Real feature/bugfix behavior tests normally belong in the repository when requested. Experimental legacy characterization/BDD may begin privately; promotion to product acceptance tests requires an explained explicit decision.

**Git cleanliness gate:** compare pre/post status, staged/unstaged diffs and relevant hashes. LOCAL_COLLABORATOR must introduce no infrastructure tracked changes or visible untracked files; preexisting user changes must remain intact. A violation yields FAIL until corrected. User-requested product changes are reported separately. Local CI simulation/proposals do not modify shared workflows and do not prove remote CI passed.

**Changing modes:** explicit project adoption may introduce shared infrastructure within scope. Converting an earlier uncommitted PROJECT bootstrap to LOCAL uses the skill's [migration procedure](../skills/quality-bootstrap/references/project-to-local.md): prove ownership and save diffs/hashes/backups; copy/adapt private tooling; verify private execution; only then restore proven bootstrap-only tracked changes and remove proven unchanged bootstrap untracked files. Classify product/experimental tests and obtain retention decisions. Stop on ambiguous attribution. Never reset/clean broadly or discard user work. Existing committed/shared files are not removed automatically.

Detailed private setup lives in the skill's [local procedure](../skills/quality-bootstrap/references/local-collaborator.md). This configuration describes agent behavior and gates; it does not create a separate enforcement service.

## Daily bounded execution

Read [execution-policy.md](policies/execution-policy.md) on every programming task. Use DEVELOPMENT LOOP for targeted feedback, then the stability gate and CERTIFICATION LOOP: FAST -> NORMAL -> DEEP_IF_REQUIRED. Reuse valid evidence instead of rerunning lower levels. Mutation follows a pilot and targets changed critical logic; full repository mutation is manual/scheduled. Two corrective retries per gate, known-blocker no-retry, cumulative mutation stop (45 min), time warnings and EFFICIENCY telemetry bound execution without lowering thresholds.

These rules apply immediately to existing setups through agent orchestration. If runners cannot support timing, pilots or invalidation, report QUALITY INFRASTRUCTURE UPDATE AVAILABLE; do not modify projects or force rebootstrap. Private workspace updates require a request. Profiles define stack controls; execution policy defines order, scope and repetition.

## Workflow

1. Inspect repository instructions, manifests, actual dependencies, scripts, CI, test configuration, and changed areas before editing.
2. Record the requirement and observable acceptance criteria. Detect all stacks from multiple independent markers and dependencies; do not infer solely from filenames.
3. Classify risk with `policies/risk-levels.md`. Use the highest applicable level across affected behavior and data; include lower-level gates.
4. Read the base policy and every applicable technology profile. Reuse installed project tools and exact existing commands. Do not invent commands or install quality tools globally. In PROJECT, add project dev dependencies only when necessary, reproducible, and within scope. In LOCAL_COLLABORATOR, use isolated private dependencies/configurations outside the repository; preserve application manifests and lockfiles.
5. Implement and add meaningful regression/behavior tests where practical.
6. During implementation run targeted feedback. After stability certify FAST -> NORMAL -> DEEP_IF_REQUIRED using the execution policy, impact ledger, mutation pilot and budgets. Reuse valid evidence, rerun only affected gates after a correction and stop uninformative retries/analysis.
7. Perform a separate adversarial pass over the final diff, looking for failure paths, security and compatibility issues, missing tests, data risks, and needless complexity. Use an independent reviewer when the environment and task policy permit; otherwise perform this second pass yourself without defending the implementation.
8. Review the final diff and report test output, measured metrics, risks, skipped checks, and CI status.

## Stack detection (non-exhaustive)

- Python/FastAPI: Python source plus `pyproject.toml`/`requirements*.txt`; confirm FastAPI dependencies/imports. Detect SQLAlchemy and pytest independently.
- PHP/Laravel: `composer.json`, `artisan`, Laravel dependencies and application structure.
- React/Vite: `package.json`, React and Vite dependencies/config (`vite.config.*`), plus JS/JSX/TS/TSX source. JavaScript and TypeScript are supported. If Electron is present, apply the Electron controls in this profile.
- TypeScript/Next.js: `package.json`, `tsconfig.json`, Next configuration/dependencies, and source structure. Use `react-vite.md` for a React/Vite app; do not load both for the same app solely due to React/TypeScript overlap. Use this profile for a distinct Next.js app or applicable non-Vite React/TypeScript stack without assuming Next.js.
- .NET: `*.csproj`, `*.sln`, project SDK and dependencies.
- Java/Spring: `pom.xml`, Gradle files, Spring dependencies/plugins and source structure. Plain Java without Spring should not be mislabeled Spring.
- Detect frontends, APIs, workers, and infrastructure separately. Load all applicable profiles for a multi-stack repository.
- If evidence is ambiguous, inspect dependencies and source structure, state the uncertainty, and use all clearly applicable controls.

## Adding a profile

Copy `profiles/_template.md`, give the profile a descriptive stack name, define reliable detection markers and project-local tools, then document risks and commands. Add a detection entry above. The base policy and risk model remain shared; no AGENTS rewrite is needed.

## Quality policy location

Use `templates/QUALITY.md` as a starting point for a new project when project creation is in scope. For existing projects, inspect first and create/adapt it only when useful and authorized by that task. In LOCAL_COLLABORATOR create/update QUALITY.local.md in the linked private workspace instead. This global setup does not create or alter any project files.

## Status vocabulary

- `PASS`: all applicable required gates passed with evidence.
- `FAIL`: an applicable required gate failed or a critical/high security issue is unresolved.
- `PARTIAL`: implementation is useful but one or more required checks could not run, metrics are unavailable, CI is pending, or a documented exception remains.
- `BLOCKED`: certification cannot proceed because of a known prerequisite/blocker or bounded execution stop. Preserve underlying failed gates as FAIL and incomplete evidence as PARTIAL; never claim PASS.
- `N/A`: a specific metric/check does not apply or cannot be measured; explain why and give the closest useful proxy when reasonable. `N/A` alone is not evidence for a numeric threshold.

Never say `DONE`, `PASS`, or `IMPLEMENTATION COMPLETE` based only on compilation or apparent correctness.