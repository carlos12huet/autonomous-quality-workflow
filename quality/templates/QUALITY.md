# Quality Policy

## Project
- Name:
- Owner/team (optional):

## Stack
- Detected stacks and versions:
- Detection evidence:
- Applicable global profiles:

## Risk baseline
- Default risk level:
- Critical domains / rationale:

## Testing
- Existing frameworks:
- Unit/feature/integration/BDD/E2E approach:
- Exact commands (from project scripts/CI):
- Test environment and production-safety notes:

## Coverage thresholds
- Changed lines: >= 90% baseline, or documented project-specific threshold:
- Changed branches: >= 85% baseline, or documented project-specific threshold:
- Measurement command/tool:

## Mutation thresholds
- Scope/risk levels:
- MSI target: >= 80% baseline where measured:
- Covered MSI target: >= 90% baseline where measured:
- Measurement command/tool:

## Critical domains
- Authentication/authorization:
- Money/payments/data/irreversible operations:
- Other:

## Critical flows
- User journeys and required E2E/contract scenarios:

## Database requirements
- Schema/migration/fresh-install/rollback requirements:
- Integrity, keys, constraints, indexes, and test database safety:

## Quality commands
- Fast/relevant checks:
- Full/CI checks:
- Deep/scheduled checks:
- Commands verified to return non-zero on gate failure:

## Security requirements
- SAST/dependencies/secrets:
- Auth, validation, and data protections:
- Acceptable exception process:

## Performance requirements
- Relevant endpoints/jobs/queries:
- Measurements and thresholds, if defined:

## Architecture
- Boundaries/invariants:
- Existing architecture checks:

## CI
- Required checks and authoritative status source:

## Exceptions
For each exception: gate, scope, reason, evidence, approver/owner if known, and follow-up/date. Exceptions never silently waive global security or quality requirements.