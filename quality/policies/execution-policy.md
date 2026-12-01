# Bounded Quality Execution

This daily execution policy applies in every repository, including existing setups, PROJECT and LOCAL_COLLABORATOR. It governs when, what scope and how often checks run. Base-policy thresholds and relevant risk/profile controls remain unchanged. Bootstrap generates compatible infrastructure; it is not required to activate these agent rules.

## Development and certification state machine

IMPLEMENTING -> TARGETED_TESTING -> STABLE -> FAST -> NORMAL -> DEEP_IF_REQUIRED -> REPORT.

During DEVELOPMENT LOOP use directly related tests, changed-file/affected-scope lint/static/format checks and quick verification. Avoid full mutation, repeated full security scans, broad suites after each small edit, and certification of unstable behavior. Incrementally test additions, then run one final affected-scope regression and the broad suite actually required by risk or repository policy.

CERTIFICATION LOOP starts when functionality is stable. Resolve existing quality fast/normal/deep command mappings; do not invent CLI commands. FAST covers relevant tests/basic lint/static and applicable build. NORMAL adds change coverage, affected integration and regression. DEEP adds required costly security, critical E2E, database/property/contract/concurrency checks and directed mutation. Levels are cumulative sets of gates, not instructions to rerun lower-level jobs: reuse valid evidence. LOW normally needs FAST; NORMAL needs NORMAL without mutation by default; HIGH/CRITICAL need applicable DEEP controls. Sensitive NORMAL logic may justify directed mutation explicitly.

Failure -> record FAIL -> identify cause -> correct relevant cause -> rerun only invalidated gates. Do not restart full validation from zero. Independent controls may continue if useful and safe; never use them to obscure the failed gate.

## Stability gate and mutation pilot

Before mutation or another costly gate, require apparently complete relevant functionality, passing directly related tests, stable fixtures/contracts, basic lint/static PASS or documented unchanged legacy debt, and no expected immediate major target changes. Validate the unmutated runner baseline before real mutation. Expensive certification must wait if these conditions fail.

Mutation follows stability, never ongoing feature/route/fixture/contract/CSP/UI redesign that affects its target. Start with a small representative MUTATION PILOT that verifies baseline tests, runner, test selection, report/parser, source mapping and environment. Pilot results do not certify the full target. Preserve useful pilot evidence; do not rerun identical mutants unnecessarily when the runner supports trustworthy reuse.

Then run TARGETED CHANGED CRITICAL LOGIC ONLY. Scope priority: changed critical function > changed class/service > changed logical region > changed critical module > whole module > whole repository. Include affected contracts and critically related transitive logic; justify and record inclusion/exclusion boundaries before running, and every later scope change. Exclude unrelated unchanged legacy, never surviving mutants to improve scores. Whole-module mutation requires a concrete justification, estimated cost and unchanged-code explanation. Whole-repository mutation is manual/scheduled only, never automatic because risk is CRITICAL. Unsupported fine selection is a tooling gap or a justified bounded module scope, not automatic expansion.

HIGH uses applicable targeted mutation of changed critical logic. CRITICAL requires directed mutation when technically viable. Required but unavailable mutation remains PARTIAL/BLOCKED with reason; no mock/skip substitutes. Applicable MSI >=80% and Covered MSI >=90% remain unchanged. Report scope, operators, generated/evaluated/completed counts, survivors, timeouts, invalid/error mutants and denominator; incomplete campaigns cannot certify a full-scope numeric target. Do not disable operators or classify mutants equivalent without evidence.

## Budgets and circuit breakers

Initial wall-clock budgets are planning defaults, not promises or weaker gates:

| Activity | Soft budget / action |
|---|---|
| Targeted test cycle | 5 min |
| quality fast | 10 min |
| quality normal | 25-30 min |
| Mutation pilot | 5-10 min |
| Targeted mutation | 20-30 min |
| Mutation hard warning | 30 min cumulative |
| Default interactive mutation stop | 45 min cumulative |
| quality deep | 60-90 min |
| Interactive task warning | 90 min total |
| HIGH/CRITICAL task warning | 120 min total |

The 45-minute mutation stop counts pilot, starts/restarts, partitions, probes and corrective retries across all targets in this task; new processes do not reset it. Track engine starts and extra jobs to expose fragmentation. At the warning, diagnose cost and information gained, stop scope expansion and report progress. At the default stop, safely terminate/checkpoint owned jobs, preserve partial reports and survivors, name remaining checks and report PARTIAL/BLOCKED. Continue beyond it only with a concrete documented scope, expected new evidence, revised finite budget and stop condition; do not silently start more probes to chase green or 100%.

When any soft budget is exceeded, inspect the bottleneck, determine whether it produces new evidence, legitimately narrow scope, report WARNING/EXCEEDED and unresolved gates, and continue only for a concrete justified reason. Inform the user on a meaningful overrun; no approval is needed for every extra minute. A task must not silently grow into hours of verification. Exhaustive repository mutation, deep performance or large fuzzing campaigns belong to explicitly requested manual runs, scheduled/nightly or specialized CI jobs. This policy does not itself create jobs/automations.

Before long commands record expected duration and check progress at bounded intervals. When significantly overdue investigate hangs, deadlocks, runaway mutation, incorrect selectors, environment and resource contention. Record command, elapsed, expected and decision. Never wait indefinitely or kill unrelated user processes. Prefer checkpointing and runner-supported graceful cancellation; preserve failures/partial results.

## Retry and known blockers

NO RETRY WITHOUT NEW INFORMATION. Initial execution plus at most two corrective retries per gate by default. Retry only after relevant source/test change, responsible configuration change, or correction of the concrete failure cause. Record cause/fix and expected new evidence. Gate identity remains stable across alternate commands, targets/partitions for the same failure and runner restarts; these do not evade the cap. A genuinely new target is recorded separately, still subject to task-wide budgets.

After the cap report PARTIAL/BLOCKED unless a concrete reason, finite extra budget and stop condition justify continuation. A deterministic threshold failure remains FAIL even if orchestration is BLOCKED. Confirm a known blocker once (e.g. fcntl unavailable on Windows), record evidence and stop repeated variants until its cause changes. Do not use misleading mocks, hacks or silent skips to manufacture PASS. A documented compatible environment may unblock execution only within authorized scope.

## Evidence ledger and change impact

Before repeating a heavy gate ask WHAT CHANGED SINCE LAST PASS? NO RELEVANT CHANGE = DO NOT RERUN EXPENSIVE GATE. Maintain a small gate ledger: gate id/scope, applicable requirement, command/config/tool/runtime, source/test/fixture/dependency/environment fingerprints, status, timestamps, evidence path, invalidation reason and retry count. Include dirty/index state; HEAD alone is insufficient. Record dependency relationships between gates.

Reuse evidence only when complete, applicable to the required scope, compatible with tool/config/environment and within any freshness rules. Unknown provenance or expired data is not reusable. Source or configuration changes invalidate affected evidence transitively. Fixes do not erase earlier failures; only a fresh affected pass supersedes them. Required broad checks still execute when there is no valid broad evidence.

| Change | Invalidate/recheck | Usually retain if no transitive impact |
|---|---|---|
| Production auth/consent/revocation logic | Related auth/contract tests, coverage, mutation, security review and affected E2E | Unrelated gates |
| HTML/CSP | Browser flow, CSP/security and related contracts | PostgreSQL/migrations/unrelated backend mutation |
| CSS/button text | Targeted UI/accessibility/visual checks and FAST | Backend DB, mutation, dependency audit |
| Test file | That test/suite, coverage and mutation if their selected tests changed; fixtures may affect other suites | Unrelated security audit/DB/E2E |
| Model/query/migration/transaction/DB-impacting serialization | Relevant DB/integration/migration/contract and affected tests | Unrelated browser checks |
| Dependency manifest/lock/runtime | Dependency security, compatibility/build and transitively affected gates | Only proven unaffected evidence |
| Tool/config/fixture/environment | All gates depending on that input | Independent gates |

These examples require impact analysis, not filename-only shortcuts: CSP can alter auth flows; fixtures can affect DB tests. HTML/CSP alone is not a reason to rerun PostgreSQL. Re-run DB integration for persistence/query/model/migration/transaction/DB serialization impact or stale/missing relevant evidence. During development prefer targeted browser tests; when stable obtain one final relevant E2E and repeat only on invalidation.

Static/lint/format use affected scope during development; run a full ratchet before close when required and reuse it thereafter if valid. Test-only changes normally require relevant test-file lint/test checks, not nine full static passes. Measure new/modified-code coverage mainly in certification, avoiding constant broad recomputation; test/selector/source changes affecting the measurement invalidate it.

Security distinguishes sensitive source/diff controls, dependency changes and legacy baseline. Auth/security-sensitive changes always require applicable diff analysis and controls. Reuse current valid npm/pip/dependency audit if dependencies and advisory freshness are unchanged. Full scans preferably run once at final required deep validation; advisory-feed changes/expiry invalidate audit evidence even without dependency changes. Preserve security Critical 0/High 0 requirements and existing explicit-exception rules. Never run automatic audit fix --force or unrelated package upgrades.

## Resources, context and analysis

Assess CPU/RAM/DB/ports before parallel work. Do not overlap mutation, large suites, browser and DB jobs if contention increases total time or corrupts shared state. Parallelize independent lightweight I/O where useful; bounded runner workers share task budgets. More jobs do not imply more confidence.

When available, Context Mode can help manage large outputs. With or without it, batch related queries, prefer a well-scoped broad query over many tiny calls, reuse stored logs and evidence, and retrieve exact errors as needed. Avoid rereading unchanged code or reports and reconsolidating identical results.

NO NEW EVIDENCE = STOP ANALYSIS LOOP. When stable evidence is sufficient, report. When a gate is clearly blocked, record the cause/next action and report; do not spend repeated analysis cycles without a new code/test/evidence/decision. Perform a separate skeptical review, but do not recursively certify unchanged conclusions.

## Telemetry and reporting

New/updated quality runners must record start/end UTC, duration, real exit (null with reason for cancellation/unavailability), scope, status, evidence reused/cache, reason for rerun, attempt count, budget and stop decision per phase/gate. Minimal JSON/Markdown suffices, e.g. reports/timing.json. Record total wall-clock verification separately from summed worker time; reused evidence is not a newly executed PASS. Interrupted tools cannot return a fabricated successful gate. Exits distinguish failed from incomplete/blocked checks using the project's documented convention.

PROJECT writes reports to an existing ignored destination (configure only during authorized infrastructure work); LOCAL_COLLABORATOR writes outside the repo in its private workspace. Metadata must not contain secrets. Without compatible runners maintain the ledger/telemetry externally as agent evidence and apply scheduling manually. Report QUALITY INFRASTRUCTURE UPDATE AVAILABLE for runner/config gaps; do not rebootstrap or edit an existing repo automatically. Private workspace updates also require the user's request.

Final QUALITY REPORT adds EFFICIENCY: phase statuses/durations; mutation scope, pilot/campaign metrics and remaining survivors; justified/redundant retries; total verification; budget PASS/WARNING/EXCEEDED; reused evidence/provenance; avoided reruns and reasons; known blockers and outstanding controls. Budget PASS means within budget, not quality PASS. A failed required gate is FAIL; unavailable/incomplete evidence is PARTIAL; certification unable to proceed is BLOCKED, preserving underlying FAILs. BLOCKED is legitimate and never substitutes for a green quality result. Adversarial review still reports findings even if certification is blocked.
