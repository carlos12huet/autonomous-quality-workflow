# PHP / Laravel Quality Profile

## Detection markers
Use `composer.json`, `artisan`, Laravel dependencies/providers, PHP source layout, and tests together. Confirm the Laravel/PHP versions and actual installed packages before selecting tools.

## Unit and feature testing
- Reuse Pest or PHPUnit already configured; do not force Pest into a PHPUnit project.
- Prioritize Feature tests for externally observable Laravel behavior: routes/APIs, validation, authorization/policies, middleware, and responses.
- Add focused unit tests for domain logic. Do not move business logic merely to make tests easier.

## Integration and critical Laravel behavior
Exercise jobs/queues, events/listeners, transactions, filesystem, cache, database constraints, and external APIs when affected. Use isolated test services; never call production. Test API behavior rather than controllers alone. Check query counts and N+1 risks on important paths. Test important migrations against both existing and fresh schemas, preserve data, and validate rollback when safe and meaningful.

## Tooling options (only if already present or justified within project scope)
- Static analysis: Larastan / PHPStan.
- Formatting: Laravel Pint when the project uses it.
- Mutation: Infection or an existing equivalent; target changed business logic for High/Critical risk.
- BDD: Behat + Gherkin for executable business scenarios when useful.
- E2E: Playwright when a navigable frontend exists and critical journeys are affected.
- Security: `composer audit`, Semgrep/SAST, and applicable dependency/secret scanning.

## Risk hotspots
Policies and authorization, request validation, mass assignment, tenant boundaries, transactions, retries/idempotency, queued work, webhook authenticity/duplicates, N+1 queries, schema changes, and serialization/API compatibility.

## Commands
Discover exact test, analysis, format, audit, mutation, and build commands from Composer scripts, installed binaries, project docs, and CI. Report unavailable tools rather than inventing commands or installing global tools.