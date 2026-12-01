# Execution Policy

Use the [Execution Policy](../quality/policies/execution-policy.md) on each programming task. Resolve `quality fast`, `quality normal` and `quality deep` as Codex requests against the verified command mappings in repository `QUALITY.md` or private `QUALITY.local.md` and `metadata.json`.

## Development and certification

| Phase | What to run |
| --- | --- |
| Development | Directly related tests and affected lint, static or format checks. |
| FAST | Relevant tests, basic lint/static checks and an applicable build. |
| NORMAL | Add changed-code coverage, integration and affected regression checks. |
| DEEP when required | Add applicable security, critical E2E, database, property, contract, concurrency and directed mutation checks. |

Start certification when behavior, relevant tests and fixtures are stable. Treat the levels as cumulative sets of gates and carry forward still-valid evidence. For applicable mutation, verify the unmutated baseline, run a small representative pilot and then target changed critical logic and related contracts. Whole-module mutation needs justification and a cost estimate. Whole-repository mutation belongs in explicit manual or scheduled work.

## Time and retries

Plan for about 5 minutes per targeted test cycle, 10 minutes for FAST, 25–30 for NORMAL and 60–90 for DEEP. Budget 5–10 minutes for the mutation pilot and 20–30 for targeted mutation. Mutation warns at 30 cumulative minutes and stops by default at 45 interactive minutes. Pilots, probes, partitions and restarts count toward the same total. Preserve partial reports and outstanding gates at a stop.

Start a gate once. By default, allow up to two corrective retries after a concrete change or new evidence. Confirm a known blocker once and record it. Stop repeating analysis when it produces no new evidence.

## Gate invalidation

Keep a ledger with the gate, scope, command, tool and runtime, input fingerprints, result, evidence path, timestamps and retries. Invalidate a gate when its inputs, required scope, environment, dependencies, fixtures or evidence freshness change. Keep independent evidence. For example, a CSS-only change can retain unrelated database evidence when the scope and inputs still match. A dependency change requires checking the affected compatibility, security and build evidence.

In the Efficiency Report, record gate status, duration, attempts, reuse, the new evidence behind reruns, pending controls and budget decisions. For mutation, record selection, evaluated and completed counts, survivors, timeouts and denominator. Distinguish wall time from summed worker time.
