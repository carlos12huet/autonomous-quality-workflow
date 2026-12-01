# Local Collaborator Mode

Use LOCAL_COLLABORATOR when your work calls for private quality infrastructure in a repository owned or shared by others. The bootstrap should announce the selected mode and the planned scope before changing infrastructure.

1. Verify the repository identity and bind it to a private workspace at `<Codex home>/quality-projects/<repository-id>/`. The private `metadata.json` and `QUALITY.local.md` record the binding and exact commands.
2. Keep private quality tools, extra infrastructure tests, logs, reports and baselines outside the repository by default. Reuse project tests and shared configuration read-only during private setup.
3. Capture Git status, staged and unstaged diffs and relevant hashes before and after. Preserve preexisting user work. If private setup adds tracked changes or visible untracked infrastructure, the cleanliness gate fails until corrected. Report separately authorized product changes.
4. Classify tests by intent. Keep tooling and gate tests private. Product behavior tests can belong in the repository when requested for the product change. Experimental legacy characterization can start privately and is promoted only after an explicit decision.

When external execution is technically impractical, the [local procedure](../skills/quality-bootstrap/references/local-collaborator.md) permits an excluded untracked fallback with safeguards. Local CI simulation supplies local evidence. Remote CI still needs an actual remote result.

## Converting an earlier shared bootstrap

The [PROJECT to LOCAL migration](../skills/quality-bootstrap/references/project-to-local.md) requires explicit authorization for an uncommitted bootstrap. Establish ownership and capture precise backups before planning cleanup. Verify the private setup first. Restore or remove only proven bootstrap changes while retaining product tests and user work according to the migration decisions. Stop cleanup on ambiguous paths.
