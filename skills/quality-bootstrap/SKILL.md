---
name: quality-bootstrap
description: Prepare repository quality infrastructure for the global Autonomous Quality Workflow, either shared in the project or private/local for a collaborator. Use for testing, coverage, mutation, analysis, security, BDD/E2E and CI setup, local quality without repository changes, or converting an uncommitted shared bootstrap to local mode.
---

# Quality Bootstrap

Use this single entrypoint for PROJECT and LOCAL_COLLABORATOR. Interpret the user's intent and repository context, not only literal arguments. Do not bootstrap a real repository while validating or evolving this skill.

## Select and announce the mode before mutation

1. Explicit intent comes first: `project`, shared/team quality, versioned configuration, or CI in the repository selects PROJECT. `local`, `collaborator`, private quality, no repository changes, or not uploading personal configuration selects LOCAL_COLLABORATOR. Recognize equivalent Spanish and English requests (`configura calidad local`, `prepara este repo sin tocar Git`). Do not treat a negated mode keyword as authorization.
2. Context: an owned new project defaults to PROJECT. Statements such as `voy a colaborar`, `el repo no es mio`, or the team does not use these configurations favor LOCAL_COLLABORATOR.
3. For routine work without a new explicit setup intent, discover existing setup: repository QUALITY.md means PROJECT; otherwise a correctly linked metadata.json plus QUALITY.local.md under the Codex quality-projects directory means LOCAL_COLLABORATOR. If both exist, PROJECT is the discovered default; do not migrate or delete either automatically. Explicit local operation can use private infrastructure alongside existing team policy without altering it.
4. An ambiguous existing/shared repository with no reliable intent or binding requires a concise clarification before infrastructure mutations. Conflicting requests such as shared CI plus no repository changes require clarification; do not silently choose PROJECT. Read-only inspection may continue.
5. Switching modes is not permission to remove earlier files. PROJECT -> LOCAL cleanup is a separate explicitly requested migration with the safeguards below.

Before changes, report selected mode and reason, repository identity/root, infrastructure files to be changed, and private workspace path when applicable. In local mode the default repository infrastructure changes are NONE; identify any necessary excluded untracked fallback explicitly before using it.

## Policy and common inspection

Resolve Codex home from `CODEX_HOME` when set, otherwise the user's `.codex` directory (`%USERPROFILE%\.codex` on Windows, `~/.codex` on Unix-like systems). From that home, read quality/README.md, quality/policies/base-quality-policy.md, quality/policies/execution-policy.md, quality/policies/risk-levels.md, global AGENTS.md, and applicable profiles. Read the target repository’s instructions in the repository itself. Repository functional rules remain authoritative within instruction precedence; personal policy adds verification and must not overwrite legitimate product rules.

Inspect manifests, resolved dependencies, lockfiles, existing tests/configuration, CI and architecture. Detect all stacks and load all matching profiles: python-fastapi, php-laravel, react-vite, typescript-next, dotnet, java-spring. For React plus Vite use react-vite for JS or TS, with conditional Electron controls; do not load typescript-next merely for overlapping React in the same app. Confirm FastAPI and Spring from real dependencies/imports. For an unsupported stack use profiles/_template.md and propose a maintained profile, rather than inventing global policy.

Reuse healthy project tooling, classify project baseline risk separately from each change, and prepare a gap analysis with justified additions. Preserve legacy baselines, ratchet new findings, and retain global changed-code coverage/mutation targets. Mode changes storage and permissible mutations, not thresholds or honest reporting. For large logs and reports, use scoped output and retain precise original error fragments. Context Mode is an optional integration.

## Load the appropriate procedure

- PROJECT: read [references/project-mode.md](references/project-mode.md). It preserves the shared setup, project-local dependencies, QUALITY.md, real exit-code gates and scoped CI workflow.
- LOCAL_COLLABORATOR: read [references/local-collaborator.md](references/local-collaborator.md) before configuring anything. Private tooling, baselines and reports stay outside the repository by default.
- Explicit conversion of an uncommitted PROJECT bootstrap: read both the local reference and [references/project-to-local.md](references/project-to-local.md). Prove ownership of each cleanup operation, preserve user work, and verify local execution before restoring anything.

## Compatible execution infrastructure

For either mode, read [execution infrastructure](references/execution-infrastructure.md) when generating/updating runners or command mappings. Implement global execution-policy timing, targeted scopes, invalidation, stability/pilot, budgets and retry limits without changing mode semantics. Daily rules live in global policy and apply without bootstrap. Existing projects get QUALITY INFRASTRUCTURE UPDATE AVAILABLE for gaps; do not modify them or private workspaces automatically.

## Results and command discovery

For `quality fast`, `quality normal`, or `quality deep`, discover mode as above and resolve exact commands from repository QUALITY.md or linked metadata.json/QUALITY.local.md. These are Codex requests, not assumed globally installed shell commands. Do not add package scripts merely to expose private commands.

Lead with QUALITY BOOTSTRAP REPORT: mode/reason, repository, private workspace, profiles, risk, existing/added/preserved controls, baseline tests/analysis/coverage/mutation/security/E2E/CI, blockers/debt/exceptions and final status. In LOCAL_COLLABORATOR also report QUALITY INFRASTRUCTURE GIT CLEANLINESS with before/after comparison and explicitly requested product changes.

READY requires applicable baseline execution and evidence; PARTIAL means usable but unavailable non-critical checks; BLOCKED means a critical prerequisite prevents verification. A cleanliness violation is FAIL until corrected and prevents READY. Never manufacture green results, weaken tests or hide debt. No commit, push, PR, branch change or remote protection update without explicit user authorization.
