# Technology Quality Profile: <name>

## Profile name
<Stack and scope>

## Detection markers
- Files, dependencies, project structure, and runtime evidence that identify this stack.
- Markers that distinguish it from related stacks.

## Unit testing
- Existing project framework and behavior to cover.

## Integration testing
- Real boundaries, test services/containers, isolation, and production-safety requirements.

## BDD
- Whether business behavior merits Gherkin and the existing runner.

## E2E
- User-critical journeys and existing tools.

## Mutation testing
- Tool already in use, target scope, and applicable risk levels.

## Static analysis
- Existing analyzers and zero-new-error expectations.

## Formatting / lint
- Existing formatter/linter and exact project command discovery.

## Security
- Stack-specific SAST, dependency, secret, authentication, authorization, and input risks.

## Architecture testing
- Boundaries and existing architecture checks.

## Property testing
- Invariants and appropriate project-local tool, when useful.

## Performance
- Meaningful measures and thresholds, if the project defines them.

## Database
- Migration, rollback, compatibility, integrity, and concurrency considerations.

## Recommended CI gates
- Gates that should be reproducible in project CI; do not configure CI unless in scope.

## Stack-specific risks
- Failure modes and high-impact operations.

## Commands
- Record exact commands only after discovering them in project manifests/scripts/CI. Do not invent commands.

## Notes
- Compatibility constraints, version-sensitive choices, exceptions, and references.