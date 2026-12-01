# Technology Quality Profile: Python / FastAPI

## Profile name
Python / FastAPI backend, including SQLAlchemy where the repository actually uses it.

## Detection markers
- Confirm Python source (`*.py`) plus project manifests such as `pyproject.toml`, `requirements*.txt`, `Pipfile`, or a supported lockfile.
- Select this profile when FastAPI is present in declared dependencies or confirmed source imports/application setup. A Python manifest alone is not enough to infer FastAPI.
- Detect SQLAlchemy and pytest independently from dependencies, imports, pytest configuration, and test layout; apply those controls only when present/relevant.
- Inspect Python version, async framework usage, Pydantic version, database/driver and migration tooling before selecting commands or compatibility-sensitive APIs.

## Unit testing
- Reuse pytest and the project's fixtures/plugins. Use `pytest-cov` for coverage when already configured or justified for this project.
- Test domain/service behavior, boundary conditions, Pydantic schemas, validation, and dependency injection without coupling tests to private implementation details.
- FastAPI route tests should use the compatible `TestClient` or async HTTP client (`httpx` where configured); confirm installed FastAPI/Starlette/httpx compatibility first.

## Integration testing
- Exercise API routes and real application boundaries: dependency overrides, authentication/authorization, SQLAlchemy sessions, transactions, migrations, external APIs, and background tasks as applicable.
- Use isolated test databases/services and deterministic fixtures. Never point tests or migrations at production or an unverified real database.
- Test sync and async paths with the project's actual event-loop and client conventions. Cover failure, rollback, retries and idempotency when material.

## BDD
Use pytest-bdd or Behave only for consequential business behavior that benefits from executable examples; reuse an existing runner. Prefer scenarios for financial calculations, permissions, state transitions, and external transactional integrations. Do not add Gherkin for trivial helpers.

## E2E
Use browser E2E only when this backend participates in a user-critical browser flow and a compatible frontend/tool already exists. Keep API behavior covered primarily with route/integration tests; do not duplicate every unit case in E2E.

## Mutation testing
Consider `mutmut` for targeted domain, service, financial, validation, and authorization logic at High/Critical risk. Prefer changed critical functions/classes/logical regions under the global execution policy; justify whole-module scope if fine selection is unsupported. Require stability and a small pilot before the bounded campaign; investigate surviving mutants. Do not add score-only tests or run a costly full-project mutation suite for trivial changes.

## Static analysis
Reuse the configured checker. Prefer one of mypy or Pyright according to project convention and compatibility; do not introduce both without a clear reason. Use project settings and prevent new errors in changed code. Ruff may provide lint and formatting when already adopted or selected as a focused gap fill.

## Formatting / lint
Prefer existing Ruff, Black, Flake8, isort, or other project formatter/linter. Avoid overlapping tools. Ensure the check command uses check/diff mode and does not silently rewrite unrelated files.

## Security
Use existing Bandit or Semgrep SAST and `pip-audit`/the project's dependency scanner when appropriate. Review authentication, authorization, request validation, secrets, injection, SSRF, unsafe deserialization, access control, and dependency advisories. Resolve or document high/critical findings according to global policy.

## Architecture testing
Check route/service/repository boundaries, dependency injection, domain isolation, and allowed dependency direction using existing conventions. Do not add a second architecture framework for a small bootstrap.

## Property testing
Consider Hypothesis when invariants matter: money, percentages, fees, balances, dates, ranges, conversions, inventory, quantities, and state transitions. Retain concrete examples and test invariants; add the project-local dependency only when the value justifies it.

## Performance
For important endpoints/jobs, measure query counts, SQLAlchemy lazy-load/N+1 behavior, response time, memory, payloads, and concurrency when meaningful. Avoid unnecessary benchmarks for low-risk changes.

## Database
When SQLAlchemy is present, verify model constraints, session lifecycle, transaction boundaries, rollback and integration behavior. Test Alembic or other migrations only when the repository uses them. Confirm schema creation/fresh migration and data preservation for consequential changes. Use isolated test databases only.

## Recommended CI gates
Run project install/lock validation, formatter/lint, static analysis, relevant pytest unit/feature/integration suites, coverage thresholds, security/dependency scan, and API/E2E checks according to risk. Ensure required commands return non-zero on failures; keep expensive mutation/E2E jobs targeted or scheduled when needed. Reuse the repository's CI provider and workflows.

## Stack-specific risks
FastAPI route authorization gaps, dependency-override mistakes, Pydantic coercion/validation behavior, request/response schema drift, async blocking or event-loop misuse, SQLAlchemy session leaks/N+1, transaction/rollback errors, migration data loss, webhook replay, concurrency, and missing idempotency.

## Commands
Discover exact commands from `pyproject.toml`, requirements/lock tooling, pytest configuration, project docs, task scripts, and CI. Use the project's environment/runner (for example, its existing virtual environment or package manager). Do not invent commands, mix package managers, or install tools globally.

## Notes
FastAPI, SQLAlchemy, async clients, Pydantic, and test-client compatibility are version-sensitive. Verify declared/resolved versions before recommending configuration changes. Add only controls that close a demonstrated gap.