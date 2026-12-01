# Authentication and session revocation · HIGH or CRITICAL?

A fictional integration introduces a webhook that updates a background audit record. If review confirms the change is limited to an important external workflow and does not grant access or handle sensitive data, HIGH can apply. Changing session revocation, on the other hand, affects whether a logged-out device retains access. Classify that change **CRITICAL**.

- **Acceptance.** A revoked session no longer grants access, retrying revocation preserves the same result, and concurrent requests respect the documented session policy.
- **Development.** Test the changed authorization boundary, failure paths and affected contracts with controlled test users.
- **Certification.** Include applicable security checks, critical E2E, concurrency and adversarial review. Once behavior, fixtures and the baseline are stable, pilot directed mutation and then scope it to changed critical logic and affected contracts.
- **Blockers.** If the required session store or runner is unavailable, record the blocker and any passing lower-level evidence. A substitute that bypasses the behavior under review cannot certify it.

[Example Quality Report BLOCKED](quality-report-blocked.md) · [Risk Levels](../docs/risk-levels.md)
