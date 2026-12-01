# Risk Levels

Assign risk for each change before implementation. Use the highest applicable level across affected behavior and data, and account for reversibility, privilege, financial impact, external dependencies and failure consequences. Assess long-term project risk separately. Revisit the classification if inspection reveals more impact. Higher levels inherit applicable lower-level gates. [Risk Levels policy](../quality/policies/risk-levels.md)

| Level | Typical change | Verification emphasis |
| --- | --- | --- |
| LOW | Copy, styling or documentation without a behavior change | Relevant format, lint, tests, build if applicable and diff review. Normally FAST. |
| NORMAL | Ordinary CRUD, application logic or validation | Add behavior and integration tests, changed coverage, relevant E2E and static analysis. Certify through NORMAL. |
| HIGH | Important business rules, queues, external integration or webhooks | Add applicable contract, architecture and security review, failure paths and targeted mutation after stability and a pilot. Include applicable DEEP checks. |
| CRITICAL | Authentication, permissions, sensitive data, money or irreversible operations | Add applicable invariants, concurrency, rollback and other safeguards, security scanning and directed mutation when technically viable. Include applicable DEEP checks. |

Risk sets the controls and their depth. The [execution policy](execution-policy.md) sets scope and sequencing. Missing tooling does not lower the risk. See [LOW](../examples/change-low.md), [NORMAL](../examples/feature-normal.md) and [authentication](../examples/authentication-critical.md) scenarios.
