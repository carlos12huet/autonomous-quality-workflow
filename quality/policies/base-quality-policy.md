# Base Quality Policy

## Core principle

> Writing code is not sufficient evidence that a task is complete.

A programming task is complete only when its acceptance criteria are met, existing behavior is protected, applicable tests and quality gates have evidence, architecture is respected, material security risks are addressed, and residual risks are reported.

## Daily execution policy

Read [execution-policy.md](execution-policy.md) for development/certification phases, stability and mutation pilot, relevant scopes, evidence invalidation, bounded retries/time and EFFICIENCY reporting. It applies to daily work without rebootstrap. Technology profiles select relevant controls; this policy schedules their execution. All numeric thresholds below remain unchanged.

## Required principles

- Prefer tests of observable behavior over implementation details.
- Reuse the project's established test framework; do not add a competing framework without a documented reason.
- Add a regression test for a bug fix when practical. Test new business rules and critical edge cases.
- Isolate or appropriately fake external integrations in unit tests; use integration tests at real boundaries where practical.
- Avoid mocks that simply restate the implementation. When practical, confirm a meaningful test fails for the expected reason before accepting it.
- Never delete or weaken a test merely to make CI green unless requirements changed and the reason is documented.
- Inspect existing architecture and conventions before adding abstractions or parallel implementations.
- Do not invent APIs, fields, configuration, business rules, or commands. Derive commands from project scripts, tooling, and CI.
- Do not install testing tools globally. In PROJECT, prefer project-local dev dependencies when needed and in scope. In LOCAL_COLLABORATOR, use isolated private workspace dependencies without editing application manifests or lockfiles; mode changes storage, not quality thresholds.
- Keep tests deterministic, isolated from production systems, and safe to rerun.

## Baseline quality gates

Apply only gates relevant to the change and its risk. The initial targets are:

| Gate | Baseline |
|---|---:|
| Required tests | 100% pass |
| Changed-line coverage | >= 90% |
| Changed-branch coverage | >= 85% |
| Mutation score (MSI) | >= 80% |
| Covered mutation score (Covered MSI) | >= 90% |
| New static-analysis errors | 0 |
| Lint errors | 0 |
| Build | Pass |
| Critical security vulnerabilities | 0 unresolved |
| High security vulnerabilities | 0 unresolved |
| Architecture violations | 0 new/unapproved |
| Critical E2E scenarios | 100% pass |

Do not pursue 100% coverage artificially. Coverage measures execution; mutation testing evaluates whether tests detect incorrect changes. Prefer changed-code or affected-module measurements for local work. Do not claim a metric that was not measured. If a tool cannot measure the requested metric, mark it `N/A`, explain why, and provide the closest meaningful proxy when reasonable. A proxy does not silently satisfy a numeric threshold.

## Test design and layers

- Unit tests: focused logic and boundary conditions.
- Feature/integration tests: application behavior across relevant services, database, events, queues, cache, filesystem, and HTTP boundaries.
- Contract tests: compatibility between front/back ends, services, providers, and producers/consumers when contracts are consequential.
- E2E: a small set of user-visible critical journeys; do not duplicate the unit suite.
- BDD/Gherkin: executable business behavior, not getters or trivial helpers.
- Property-based tests: invariants for money, percentages, fees, tax, dates, ranges, conversions, balances, inventory, quantities, algorithms, and mathematical rules.
- Mutation tests: targeted at changed/high-risk business logic; investigate surviving mutants instead of adding score-only tests.
- Visual regression: focused on important interfaces affected by visual changes, not indiscriminate snapshots.

## Database, performance, security, architecture

- For schema changes, evaluate migration from the previous schema, fresh install, keys/constraints/indexes, data preservation, rollback, compatibility, and downtime. Critical migrations require explicit evidence against silent data loss.
- For important endpoints/jobs, measure relevant execution time, query count/N+1 behavior, memory, payload, duration, p95/p99, load, concurrency, or idempotency as appropriate. Do not block trivial edits with irrelevant benchmarks.
- Check applicable SAST, dependency and secret scanning, authentication, authorization, validation, injection, unsafe deserialization, SSRF, XSS, CSRF, mass assignment, and broken access control risks.
- Critical or High vulnerabilities must be resolved or covered by an explicit documented exception before a PASS.
- Preserve architecture and backward compatibility. Run existing architecture checks when available and add focused checks for consequential boundaries.

## Definition of Done

A programming task's final state must account for: requirements and acceptance criteria; implementation; relevant and regression tests; static analysis; lint; build; applicable coverage and mutation targets; security and architecture gates; critical E2E; known risks; final diff review; and a quality report. Not every gate applies to every task; explain exclusions. A required failure yields `FAIL`; a required but unavailable check yields `PARTIAL`. Never relabel a failure as a pass. `BLOCKED` describes certification that cannot proceed because of a known blocker or exhausted justified execution; retain underlying gate FAIL/PARTIAL and missing evidence explicitly.

## Prohibited ways to manufacture a green result

Do not delete failing tests, lower thresholds silently, exclude code arbitrarily from coverage, disable mutation operators solely to improve scores, ignore analyzer errors without explanation, redefine requirements to fit code, or mock away the behavior under test. Record a legitimate exception and its reason explicitly.

## Independent review and reporting

After automated checks pass, make an adversarial pass over the diff (or use an independent reviewer when available and permitted). Seek incorrect assumptions, missing edge cases, races, authorization bypasses, leaks, duplicate implementations, N+1 queries, broken transactions/rollback/idempotency, breaking API changes, dead code, unhandled failures, overengineering, and architecture violations.

CI is an independent arbiter when the repository has CI. Local success does not substitute for pending CI. Do not change project CI unless that task includes it.

The final response leads with a compact `QUALITY REPORT`: change, risk, detected stack, test counts, coverage, mutation, static analysis, security, architecture, performance if measured, adversarial findings, CI state, and final status. Then include what changed, important decisions, risks, and checks not run. Highlight human-attention changes: destructive migrations, money/payments, auth/access, encryption/PII, breaking public APIs, infrastructure, irreversible actions, security-sensitive code, and major architecture. Do not make a file-by-file narrative the main report.