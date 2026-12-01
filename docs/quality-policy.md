# Quality Policy

The base policy applies across stacks. Start with the change requirements, observable acceptance criteria and risk. Select the gates relevant to the touched behavior and record why a gate applies. Choose the actual commands from existing project configuration or authorized bootstrap mappings. [Base Quality Policy](../quality/policies/base-quality-policy.md)

| Gate family | What to establish |
| --- | --- |
| Tests and critical E2E | All required tests and applicable critical journeys pass. |
| Changed coverage | At least 90% of changed lines and 85% of changed branches when applicable. Report unavailable metrics as `N/A` with a reason. |
| Mutation | Applicable targets are MSI ≥80% and Covered MSI ≥90%. Measure the selected scope after stability and a pilot. |
| Analysis, lint and build | Zero new static-analysis errors, zero lint errors and a passing applicable build. |
| Security and architecture | Zero unresolved critical or high security vulnerabilities and zero new or unapproved architecture violations. Record any justified exception and its status. |

Use a **baseline** to record existing legacy findings and a **ratchet** to prevent new findings or increases in debt while improving the baseline over time. Apply changed-code targets to the change. Keep baseline measurements, scope and provenance visible. Review the final diff independently when available and permitted, or make a separate adversarial pass.

## Quality Report

Record acceptance criteria, risk, stacks, commands and scopes, results and counts, coverage, mutation, static analysis, security, architecture, performance where measured, review findings, CI state and unresolved risks. Add efficiency evidence from the [execution policy](execution-policy.md). An unmeasured metric belongs in `N/A` with a reason and, when meaningful, a proxy. A proxy alone does not meet a numeric target.

| Status | Evidence |
| --- | --- |
| `PASS` | All applicable required gates passed. |
| `FAIL` | A required gate failed or an unresolved high or critical security issue remains. |
| `PARTIAL` | Applicable evidence is incomplete, CI is pending, or a documented exception remains. |
| `BLOCKED` | Certification cannot proceed because a concrete prerequisite, blocker or bounded stop prevents it. Preserve any underlying failed or incomplete gate. |

See the fictional [PASS report](../examples/quality-report-pass.md) and [BLOCKED report](../examples/quality-report-blocked.md).
