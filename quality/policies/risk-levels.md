# Risk Levels

Assign a level before implementation. Consider blast radius, reversibility, data sensitivity, privilege, financial impact, external dependencies, and failure consequences. If a change spans areas, choose the highest applicable level. Higher levels inherit applicable lower-level gates, reusing valid evidence rather than rerunning them. Read [execution-policy.md](execution-policy.md) for sequencing/budgets; risk selects relevant controls, not whole-module/repository scope.

## LEVEL 1 — LOW

Examples: copy/text, styles, small visual changes, documentation, or a trivial refactor with no behavior change.

Gates: formatter; relevant lint; build when applicable; existing relevant tests; inspect the final diff. Use focused visual verification for UI changes when available. Normally FAST only: no mutation, deep security or full E2E unless newly discovered impact raises risk.

## LEVEL 2 — NORMAL

Examples: CRUD, ordinary components/endpoints, validation, or non-critical application logic.

Add: unit/behavior tests; feature/integration tests; changed-code coverage; relevant E2E; static analysis. Check validation and authorization wherever the behavior crosses those boundaries. Certify through NORMAL, including applicable build. Mutation is not a default gate; justify it only for particularly sensitive logic (and revise risk if warranted).

## LEVEL 3 — HIGH

Examples: business rules, webhooks, queues, synchronization, external integrations, order processing, or important document generation.

Add: business-focused BDD/Gherkin when useful; targeted mutation testing of changed critical logic after stability and a pilot; security analysis; architecture checks; contract tests where applicable; adversarial review. Exercise retries, duplicate delivery, and failure paths where relevant.

## LEVEL 4 — CRITICAL

Examples: authentication, authorization, permissions, payments, wallets, accounting, balances, transfers, sensitive data, migrations with data-loss risk, or irreversible actions.

Add as applicable: property-based invariants; contract tests; migration testing and rollback validation; directed mutation obligatory when technically viable, after stability and a pilot; security scanning; performance/load checks; concurrency and idempotency; adversarial/failure-path tests; independent reviewer pass when available and permitted.

HIGH/CRITICAL use applicable DEEP checks, including relevant integration/security/critical E2E. Whole-module mutation needs justification; whole-repository mutation is manual/scheduled only. Unavailable required mutation is PARTIAL/BLOCKED, never a silent exemption.

Explicitly surface critical changes in the report. Validate safeguards and failure behavior; do not rely only on happy-path tests.

## Classification notes

- Risk may be revised upward when discovery reveals broader impact; record the reason.
- A lower classification must be justified by the actual scope and evidence.
- Missing test infrastructure does not lower risk. Report required checks that could not run as `PARTIAL` and document the next step.
- Document each applicable gate and any justified exception in the quality report; never silently drop a control.