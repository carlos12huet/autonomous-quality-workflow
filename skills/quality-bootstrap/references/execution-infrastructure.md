# Compatible bounded execution infrastructure

Read <Codex home>/quality/policies/execution-policy.md first; it owns daily rules and budgets. This reference defines infrastructure generated during an authorized bootstrap/update in either mode, not a second runner framework to install universally.

## Command planning

Reuse project tools and mappings. Define targeted development commands and cumulative FAST/NORMAL/DEEP gate sets. Deep includes applicable directed mutation, never implicit full-module/repository mutation. Each gate has a stable id, risk applicability, selector/scope, prerequisite/dependency ids, exact executable/args/cwd/environment, relevant input fingerprints, freshness rules, expected duration/budget and real exit semantics. Scope selection must map to real runner support; report unsupported fine selection instead of inventing flags. Supply a small representative mutation pilot and baseline test prerequisite; require the stability decision before its campaign. Existing tests remain authoritative.

Reuse valid evidence across levels and invocations; a dispatcher must not simply call fast again from normal and then repeat normal from deep. Before reuse verify input hashes, tool/config/environment, selected tests/fixtures, dependency/advisory freshness and required scope. Missing/unknown metadata means no reusable evidence. If changed-file selection is not trustworthy, run a justified affected suite. Do not omit required broad regression.

## Minimal durable records

Use simple JSON or Markdown; extend existing schemas compatibly. Example gate entry (fields are a data contract, not invented project CLI):

```json
{
  "schema_version": 1,
  "gate_id": "auth-targeted-mutation",
  "phase": "DEEP",
  "scope": {"sources": [], "tests": [], "reason": ""},
  "command": {"executable": "", "args": [], "cwd": ""},
  "inputs": {"fingerprints": {}, "tool_version": "", "environment": "", "freshness_until": null},
  "start_utc": null,
  "end_utc": null,
  "duration_seconds": null,
  "exit_code": null,
  "status": "PENDING",
  "evidence_path": null,
  "reused_evidence": null,
  "reason_for_rerun": null,
  "corrective_retries": 0,
  "budget_seconds": null,
  "stop_decision": null
}
```

Populate actual facts at execution; null is not a pass. Link reused reports to their original timestamps/fingerprints. Record gate dependency invalidation, cause/fix for each corrective retry, blockers, selected mutation counts/survivors, engine starts/extra jobs and task-wide cumulative elapsed budget. Record task wall clock separately from summed phase/worker time. No secrets/environment contents in records.

Implement runner-supported bounded waiting, progress diagnosis, graceful cancellation/checkpointing, two corrective retries maximum by default and cumulative mutation pilot/campaign stop. Partitions/restarts must share counters/budget. Exceeded/incomplete gates remain non-success; never swallow exits or convert cancellation to PASS. Where runner enforcement is unavailable, document a safe manual orchestration procedure and report the automation gap accurately.

## Storage and modes

PROJECT: runner/config changes only within requested setup scope; timing/evidence reports go to an existing ignored output path, with necessary exclusion changes only in authorized infrastructure work. CI remains scoped; proposed exhaustive jobs run only when configured/authorized, no remote protection changes.

LOCAL_COLLABORATOR: launchers/configs/metadata/timing/reports remain in the linked external quality-projects workspace. Preserve manifests, CI, repository configuration and the Git cleanliness gate. Respect isolated tooling and safe mutation sandbox rules. No private workspace update without the user's request.

Existing configured projects do not need immediate rebootstrap. Apply global scheduling and externally record evidence now; report QUALITY INFRASTRUCTURE UPDATE AVAILABLE for missing capabilities. Do not alter a repo as a side effect of entering it. Validate generated mappings/pilot/exit/reuse/cancellation when an actual infrastructure task is authorized; this skill update alone must not run project checks.
