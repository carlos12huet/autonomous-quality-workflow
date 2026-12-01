# Uncommitted PROJECT -> LOCAL migration

Read the [local procedure](local-collaborator.md) first. This procedure applies only when the user explicitly requests conversion of a prior uncommitted shared bootstrap. Use fictional repositories for skill validation. Committed/shared infrastructure is outside this cleanup procedure; propose a separate team-reviewed change if removal is requested.

## Inventory and ownership before cleanup

1. Inspect Git status including untracked files, HEAD, index, staged/unstaged diffs and file contents. Identify prior bootstrap evidence (recorded plans/diffs, session records, generated-file provenance and hashes) and all preexisting/subsequent user work. A familiar filename or quality-looking directory is not proof of ownership.
2. Save a migration manifest in the private workspace: each exact path, tracked/untracked state, HEAD/index/current hashes, staged/unstaged patches, attribution, intended action, test classification and verified backup path. Back up necessary bytes/diffs before restoring anything; keep sensitive backups access-restricted and redact reports, never collect .env or secrets as metadata.
3. Classify every new test by behavior: QUALITY_INFRASTRUCTURE moves private; PRODUCT_BEHAVIOR is proposed for retention in the repository; EXPERIMENTAL_CHARACTERIZATION gets an explicit user choice. Do not delete or relocate product tests without the user's decision. Preserve user-selected product changes.
4. If attribution is ambiguous or a file combines bootstrap edits with later user work, stop cleanup on those paths and ask a concise question showing the concrete diff/action needing confirmation. Continue reversible private preparation. Do not invent the user's pre-bootstrap bytes or use HEAD as a substitute for an unknown original state.

## Prepare and verify private operation first

5. Copy the proven necessary infrastructure to the stable private workspace, adapting absolute/cwd/config/report paths and isolated dependencies. Preserve manifests/locks there as install inputs; do not copy the whole product suite as permanent private tests. Generate sanitized metadata.json, QUALITY.local.md and baseline provenance.
6. Run a meaningful basic verification from the private workspace using existing product tests and safely isolated services. Verify real exit codes and module/dependency resolution. If it fails, report PARTIAL/BLOCKED and retain repository artifacts; do not remove the working infrastructure merely because copying succeeded.

## Directed cleanup only after verification

7. Recheck hashes/diffs immediately before each cleanup. Restore only tracked files or exact hunks proven to contain exclusively this bootstrap's changes, to a captured pre-bootstrap state. Preserve both working-tree bytes and staging of user edits. Do not blindly git restore from HEAD or unstage everything when a file had preexisting work. For mixed files, reconstruct only a proven bootstrap patch removal with backup and user-approved resolution if ambiguous.
8. Delete only exact untracked files demonstrated to be bootstrap-created and unchanged by later user work. Resolve absolute paths and verify containment before a recursive operation; prefer individual file removals, then empty directories. Never use git reset --hard, git clean -fd, wildcard deletion or a folder-wide reset. Never follow a symlink/junction into another directory for cleanup.
9. Compare captured user bytes/hashes, staged patches and untracked inventory after cleanup. The tree must be clean with respect to private infrastructure, not necessarily globally clean. Retain exactly the user's original changes plus explicitly chosen product tests/code. Run git status and git diff --stat and report each retained difference.

## Completion

Run the local Git cleanliness gate and a final basic check with the repository configurations now restored. A regression requires investigating only migration-owned changes with backups intact. Report mode LOCAL_COLLABORATOR, moved infrastructure, proven restorations/removals, retained product tests, preserved user work, pending choices, command mappings, verification and cleanliness status. Do not commit, push, create a PR or change branches.

A request such as "$quality-bootstrap: Convert the existing uncommitted Example App quality bootstrap to LOCAL_COLLABORATOR mode. Preserve all user work and do not commit anything." selects this procedure. It authorizes proven migration actions, not discarding ambiguous user work.
