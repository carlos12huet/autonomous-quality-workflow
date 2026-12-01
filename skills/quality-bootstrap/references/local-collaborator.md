# LOCAL_COLLABORATOR procedure

> The Quality System may inspect and test the repository, but its private infrastructure must not become repository changes.

## Storage and stable binding

Prefer <Codex home>/quality-projects/<repository-id>/. This is private per-repository storage, not a second skill or a global installation of stack tools. It must be reproducible and removable without harming the application.

Normalize the chosen Git remote (prefer origin, otherwise a verified canonical remote): strip credentials, handle SSH/HTTPS syntax, retain provider host and owner/repository identity, and remove only the terminal .git suffix. Prefer <owner>__<repo> as the readable identifier, e.g. `example-team__example-app`. Sanitize Windows-invalid/reserved names. Check metadata before reusing the path; append a short SHA-256 of canonical host/owner/repo when identities collide (including different providers). Never bind solely by folder basename.

Without a remote, use local__<repo-name>__<stable-hash> from the resolved absolute root (case-normalized on Windows). Do not use Python's randomized hash. On relocation, a verified same canonical remote may rebind the stored root; for remote-less projects require a confirmed rebind rather than guessing. Separate concurrent checkouts/worktrees with checkout-specific reports/baselines so one does not overwrite another's evidence.

Create metadata.json, QUALITY.local.md, baseline.json and needed python/node/configs/scripts/features/tests/reports subdirectories only as justified. Do not pre-create every tool scaffold. Metadata records schema version, sanitized canonical remote/identity, repository root, observed default branch (null if unknown), mode LOCAL_COLLABORATOR, selected profiles, workspace paths, command entrypoints/cwd/environments, and baseline source commit/fingerprint. Never store tokens, passwords, credentials, .env content or credential-bearing remote URLs. Do not change branches to determine the default branch.

QUALITY.local.md records repository identity/root, stacks/profiles, project risk, legacy baseline, thresholds, private tools and exact commands, blockers, security debt, coverage/mutation baselines, exceptions and last baseline source commit. Record dirty/staged fingerprints alongside HEAD; HEAD alone does not identify uncommitted source. Reject stale baseline/mutation evidence when relevant sources, tests/configs or tool versions change.

## Permissible repository effects

Record initial Git status, staged/unstaged diff and relevant file hashes before execution. Existing user changes must remain intact. Do not modify tracked files solely for personal quality setup: manifests/lockfiles, requirements, pyproject/setup/tox, Vitest/Jest/ESLint/Prettier/Stryker configuration, workflows, QUALITY.md, AGENTS.md or .gitignore. Do not hide tracked changes with skip-worktree or assume-unchanged. A tracked configuration exception requires explicit authorization for named files and must be reported; it does not silently qualify for the default cleanliness gate.

Reuse existing tracked configurations as read-only authority. If external configuration is technically impractical, a private untracked .codex-quality-local/ directory is a last resort: first verify it is not tracked, does not exist with user content, and is not a conflicting symlink. Resolve the actual Git info/exclude path with Git (worktrees may not have a .git directory); append an exact anchored exclusion preserving prior contents. Never modify .gitignore. Report the fallback and technical reason before use. A non-Git directory cannot use this fallback to claim Git cleanliness; prefer external storage and report Git gate N/A.

## Isolated tools and execution

- Python: create an isolated environment/lock in workspace/python (e.g. .venv) for needed pytest-cov, Ruff, mypy/Pyright, Bandit/Semgrep, pip-audit, Hypothesis, BDD or mutmut. Use an existing application environment safely, or reproduce runtime plus quality dependencies in an isolated environment from existing declarations without editing them. Document Python/runner, resolved versions, install inputs and lock. Avoid installing personal tooling into the application's environment by default.
- Node: workspace/node owns its package.json, package-lock.json and node_modules. Use explicit executable/config/source paths and the correct repository/application cwd; reuse existing installed application dependencies safely. Verify module/peer resolution, especially React/Vitest/Vite/coverage plugins; a separate node_modules directory does not automatically resolve app imports. Avoid undocumented NODE_PATH hacks. If the tool cannot run safely from isolated/private configuration, report a gap instead of altering the application's manifest/lockfile.
- Other stacks: apply the same isolated/config-overlay approach compatible with the existing ecosystem; missing safe support is PARTIAL/BLOCKED rather than permission to change shared configuration.

Run existing pytest/Vitest/JUnit/xUnit/etc. tests in place with their repository configuration. Do not copy whole suites permanently to private storage or replace their authority with personal tests. Prefer CLI overlays where supported. Run format/lint in check mode; never format legacy wholesale. Use repository Ruff/ESLint/etc. configuration if present, otherwise private config. Store finding baselines externally and ratchet new findings.

Redirect coverage, mutation, logs, caches, screenshots, packaging outputs and temporary files to reports/private storage where supported. Inspect tool defaults before running; prevent accidental .coverage, coverage/, reports/, configuration edits and generated app files from becoming new Git changes. Use safe isolated test databases and filesystem fixtures. Check builds/Electron packaging for side effects before execution.

Measure legacy, changed-line and changed-branch coverage where supported. Keep global targets and report N/A with reasons for unsupported metrics. Private mutation config targets actual repository source plus existing tests; retain legacy floor and new/changed code targets. If mutation rewrites source, use a tool-supported isolated sandbox outside the repository rather than mutating the user's working tree; if safe execution is unavailable, report it. Investigate surviving mutants and reject stale evidence.

Audit dependencies and run applicable SAST/secrets checks without repair. Never run npm audit fix, npm audit fix --force or upgrade runtime packages in the project automatically. Report findings/debt without converting them into unrelated application changes.

## Test classification

- QUALITY_INFRASTRUCTURE: gate threshold tests, baseline fingerprints, stale evidence rejection, Electron scanner checks. Keep these private outside the repository.
- PRODUCT_BEHAVIOR: stable real product rules such as authorization, balances or invoice rounding. When explicitly requested in a feature/bugfix, these normally belong in the repository and may go in its eventual PR. Local setup alone does not authorize adding product tests.
- EXPERIMENTAL_CHARACTERIZATION: exploratory legacy checks may start privately. Recommend promotion when a stable product rule is established; explain and obtain the user's decision before promotion.

Apply the same distinction to Gherkin: exploratory scenarios may live in workspace/features; actual team acceptance criteria should be proposed for repository inclusion explicitly. Classify by what a test verifies, not by its folder.

## Bounded execution support

For authorized private runner updates use [execution-infrastructure.md](execution-infrastructure.md) and the global execution policy. Store timing/ledger outside the repo, validate reuse/invalidation and pilot selectors, and share retry/mutation budgets across processes. Preserve mode semantics and the cleanliness gate. Existing private setup is not permission to update it automatically.

## Commands, CI and Git gate

Store verified fast/normal/deep command mappings (actual executable, args, cwd, environment and report destination) in metadata and QUALITY.local.md. Private launchers may live in workspace/scripts. `quality fast/normal/deep` asks Codex to resolve these mappings; no repository package script or global executable is implied.

Do not create/edit repository CI, GitLab CI or branch protection in local mode. Simulate applicable jobs locally and optionally write a CI proposal only inside the private workspace. Distinguish local checks from actual CI results; never claim CI PASS from a simulation.

After all checks, compare original and final Git status, index/staged diff, unstaged diff, and relevant file contents, not just whether status is empty. Preserve preexisting user work, including untracked files. Infrastructure must add neither tracked changes nor visible untracked files. Explicitly requested product code/tests are separately identified, not hidden as infrastructure exceptions. Also verify ignored fallback contents have not overwritten user data.

Report QUALITY INFRASTRUCTURE GIT CLEANLINESS = PASS only when this condition is evidenced. Any infrastructure violation yields LOCAL BOOTSTRAP STATUS = FAIL until corrected. Fix only changes proven to be this invocation's own artifacts; do not clean away unknown changes. Keep private reports/metadata and named exclusions out of staged changes. A preexisting dirty tree can still pass this gate if preserved exactly.
