# PROJECT mode

Use this reference only after selecting PROJECT in SKILL.md. The existing shared-repository bootstrap workflow follows. Never run a real bootstrap while validating this skill.

## Global policy sources

Resolve Codex home from `CODEX_HOME` when set, otherwise the user's `.codex` directory (`%USERPROFILE%\.codex` on Windows, `~/.codex` on Unix-like systems). Follow these global sources from Codex home. Keep `QUALITY.md` focused on project-specific policy.

- `quality/README.md`
- `quality/policies/base-quality-policy.md`
- `quality/policies/execution-policy.md`
- `quality/policies/risk-levels.md`
- `quality/profiles/_template.md`
- Every profile that matches the detected stack: `python-fastapi.md`, `php-laravel.md`, `react-vite.md`, `typescript-next.md`, `dotnet.md`, and/or `java-spring.md`.
- Global `AGENTS.md` instructions are also in force.

Use scoped output for large repository listings, dependency output, test logs, coverage, mutation, static analysis, and CI output. Retrieve exact error fragments when needed. Context Mode is an optional integration.

## Workflow

1. **Inspect before changing anything.** Read repository and applicable parent `AGENTS.md` files, existing `QUALITY.md`, manifests/lockfiles, source layout, test configuration, scripts, CI, containers, and relevant tests. Search for equivalent configuration before creating files. At minimum inspect relevant equivalents of:
   - `composer.json` / `composer.lock`, `artisan`, `phpunit.xml*`, `pest.php`, `phpstan.neon*`, Pint and Infection configuration;
   - `package.json` and its lockfile, `tsconfig.json`, lint/test/build scripts, Vitest/Jest/Playwright/Stryker configuration;
   - `*.csproj`, `*.sln`, test projects and solution analyzers;
   - `pom.xml`, `build.gradle`, `build.gradle.kts`, Maven/Gradle wrappers and Spring dependencies;
   - `.github/workflows/*`, `.gitlab-ci.yml`, Dockerfiles and compose files;
   - `tests/`, `test/`, `spec/`, `features/`, and `e2e/` when present.
2. **Detect every stack.** Use multiple indicators: manifests, actual dependencies, configuration, runtime, and source structure. Do not rely only on filenames. Combine profiles for multi-stack repositories (for example, Python/FastAPI API plus React/Vite frontend). Select `python-fastapi.md` only when FastAPI is evidenced; detect SQLAlchemy independently. Select `react-vite.md` when React and Vite are both evidenced, for JavaScript or TypeScript. Do not also load `typescript-next.md` solely for that same React/Vite app; load it for a distinct Next.js app or applicable non-Vite React/TypeScript stack. Detect Electron within `react-vite.md` and add its desktop controls; do not load a separate Electron profile. Confirm Spring dependencies before choosing the Java/Spring profile.
3. **Handle an unsupported stack honestly.** Read `profiles/_template.md`, report that no maintained profile exists, and propose a global profile. Configure only basic checks that are clearly compatible and already supported by the project; do not invent a policy or create a new global profile without authorization.
4. **Detect existing tools and project maturity.** Reuse healthy test frameworks and tooling. Do not migrate PHPUnit to Pest, Jest to Vitest, or NUnit to xUnit just because another option appears in a profile. Identify flaky tests, failing baseline checks, existing coverage/static-analysis debt, and whether the project is new or legacy.
5. **Classify project baseline risk** using `quality/policies/risk-levels.md` and sensitive domains found in code/config/docs: payments, finance, wallets, accounting, authentication/authorization, health/PII, ticket validation, sensitive data, irreversible operations, and transactional external integrations. Keep this project baseline distinct from the risk level of the current change.
6. **Prepare a gap analysis and a concise plan** before changing project files. Separate existing, missing, applicable, optional/not needed, and blocked controls. Require a concrete quality reason before adding a tool. Proceed with the requested bootstrap; seek clarification only for a consequential ambiguity, destructive/production side effect, or choice that cannot reasonably be inferred.
7. Show the gap analysis and proposed changes in a concise plan before editing. **Configure only appropriate project-local tooling.** Preserve current architecture and application behavior. Prefer dev dependencies and tools already used by the repository. Never install testing tools globally. Use project-local dependencies only when needed, reproducible, compatible, and within the requested setup scope.
8. **Establish project quality policy.** If `QUALITY.md` is absent, use the global `quality/templates/QUALITY.md` as a starting point and fill it with observed facts, applicable gates, critical domains/flows, exact commands, CI requirements, and exceptions. If one already exists, preserve its structure/content and make focused updates only. Do not add irrelevant requirements.
9. **Run a safe baseline** after setup: relevant existing tests, format/lint, build, static analysis, coverage, security and other applicable checks. Use an isolated test database/services; never aim tests or migrations at production or a real user database. Capture real exit codes and useful summaries. Do not keep retrying flaky tests until one run passes.
10. **Set up CI only within scope.** For GitHub Actions, create `.github/workflows/quality.yml` if appropriate, or carefully extend an existing workflow after reading it. Do not replace workflows wholesale. Keep jobs proportional and runnable, with non-zero exits on failed gates. For another CI provider, follow its existing conventions. Do not create CI when it is outside the bootstrap request.
11. **Review results and changes.** Check the final diff and working tree. Do not fix unrelated application bugs or refactor business logic as part of bootstrap; report discoveries. Never commit, push, create a PR, or change branches unless explicitly requested. Do not change remote branch protection. When Git is available, report `git status` and `git diff --stat` and summarize modifications.
12. **Report accurately** using the format below. Do not call a repository READY if its basic verification cannot execute.

## Stack-specific setup

Use the matching global profile for detailed controls and detect the real project versions before configuring anything:

- **Python/FastAPI:** reuse pytest; consider pytest-cov, Ruff, one of mypy/Pyright, targeted mutmut, Hypothesis, pytest-bdd/Behave, Bandit/Semgrep, and `pip-audit` only when relevant. Cover routes, Pydantic validation, dependency injection, auth, SQLAlchemy sessions/transactions/migrations, async behavior, external APIs, and database integration using isolated test services.
- **PHP/Laravel:** reuse Pest/PHPUnit; consider Larastan/PHPStan, Pint, targeted Infection, Behat, Playwright, Semgrep, and `composer audit` only when relevant. Cover validation, policies/authorization, services, database/transactions, jobs/queues, events/listeners, webhooks, API behavior, migrations, and critical business rules as applicable.
- **React/Vite:** reuse Vitest/Jest and Testing Library; consider ESLint, TypeScript checking when applicable, targeted StrykerJS, Cucumber.js, Playwright, accessibility checks, dependency scanning, and compatible SAST only when relevant. Cover components/hooks/contexts/routing/API clients/forms, accessibility, browser E2E, and visual regression when useful. If Electron is present, also verify main/preload/renderer boundaries, IPC, isolation settings, filesystem access, packaging, and desktop integrations.
- **TypeScript/React/Next.js:** reuse Vitest/Jest and the package manager in the lockfile; consider type checking, ESLint, targeted StrykerJS, Cucumber.js, Playwright, dependency scanning, and SAST. Cover components/hooks, APIs, server actions, SSR, client/server boundaries, accessibility, hydration, E2E, or visual regression when relevant.
- **.NET:** reuse xUnit/NUnit/MSTest; consider Roslyn analyzers, `dotnet format`, targeted Stryker.NET, Reqnroll, Playwright, CodeQL/SAST. Cover ASP.NET endpoints, authorization, DI, EF Core, migrations, transactions, integration, and concurrency when relevant.
- **Java/Spring:** reuse the configured Java test framework (JUnit 5 is a reference for compatible projects); consider Spring Boot Test, Cucumber JVM, targeted PIT, SpotBugs/Checkstyle, Testcontainers, SAST, and dependency analysis. Cover services, repositories, controllers, Spring Security, transactions, persistence, external APIs, messaging, and concurrency when relevant.

Do not install every tool listed in a profile. Use project evidence and the gap analysis to choose. For databases, verify migration/fresh-schema behavior, constraints, indexes, integrity, transactions, and rollback as applicable; no destructive operations against real databases. Consider contract checks where OpenAPI/Swagger, JSON Schema, GraphQL, protobuf, or an existing provider/consumer contract is available. Use property-based testing for mathematical/domain invariants when a compatible tool already exists or a justified project-local addition is in scope.

## Legacy versus new projects

For an existing/legacy repository, record its baseline debt in `QUALITY.md`. Do not impose global thresholds on unrelated legacy code if reaching them requires a broad rewrite. Prevent new static-analysis errors and debt increase; enforce global changed-line coverage (>=90%) and changed-branch coverage (>=85%) for changed code where measurable; require applicable mutation targets for new/modified High/Critical business logic. Improve unrelated legacy coverage progressively.

For a new project, establish the full applicable baseline from the beginning: test framework, static analysis, formatter/linter, coverage, security baseline, and CI where in scope. Add BDD, mutation, E2E, architecture, and property tests only when their risk/domain benefits justify them. Do not create avoidable technical debt.

## Gates and actual enforcement

Prefer gates that return a real non-zero exit code when a required check fails: tests, build, lint, static analysis, coverage and mutation thresholds. Confirm scripts run against the intended project and do not merely print a report while exiting successfully. Reuse idiomatic project commands. Where useful and supported, provide fast/normal/deep commands (fast: relevant tests/basic lint/static/build; normal: valid fast evidence plus change coverage/affected integration; deep: applicable costly security/E2E and directed mutation after stability/pilot, reusing valid earlier evidence), but do not force those exact names.

- Coverage targets: changed lines >=90%, changed branches >=85%. Do not chase artificial 100% or exclude code only to improve a score.
- Target mutation at domain/services/business logic, financial calculations, authorization, and critical utilities. Use focused PR checks after stability/pilot; broader whole-repository campaigns are manual/scheduled only, with whole-module scope justified explicitly. Targets: MSI >=80%, Covered MSI >=90%, unless an explicit documented project override exists.
- Configure BDD for consequential business behavior, not trivial methods. Prioritize money, payments, orders, permissions, state transitions, ticket validation, wallets, critical workflows, and transactional integrations.
- E2E should cover a focused set of critical user journeys, not duplicate unit tests. Add visual regression only for important interfaces affected by visual changes.
- Security checks should cover applicable dependency vulnerabilities, secrets, SAST, authentication, authorization, input validation, injection, XSS/CSRF/SSRF, mass assignment, unsafe deserialization, and access control. Document Critical vulnerabilities; do not claim READY with a known unresolved Critical or High vulnerability without an explicit documented exception.
- CI is an independent arbiter. Document suggested GitHub Required Status Checks when applicable, but never change remote branch protection automatically.

## Preserve behavior and report debt

This is quality-infrastructure work, not a refactor. Do not rewrite business logic, redesign architecture, rename unrelated code, or migrate frameworks. If a check exposes a product bug, report it; fix only when required to establish safe infrastructure and the correction is clearly non-functional or the user separately authorizes it. Record existing low coverage, failing tests, analyzer/security warnings, architecture problems, and flaky tests. Never weaken tests, thresholds, security gates, or mutation operators to manufacture a green result.

## Final report

Start with:

```text
QUALITY BOOTSTRAP REPORT
Project:
Stack:
Profiles:
Project Risk: LOW | NORMAL | HIGH | CRITICAL
Existing Quality Infrastructure:
Added:
Preserved:
Not Added / Reason:

BASELINE
Tests:
Static Analysis:
Coverage:
Mutation:
Security:
E2E:
CI:

Status: READY | PARTIAL | BLOCKED
```

- **READY:** infrastructure is configured and required baseline checks execute successfully; new changes can be protected by the configured gates.
- **PARTIAL:** usable workflow, but one or more non-critical controls could not be configured or measured. Name each gap and next step.
- **BLOCKED:** a critical prerequisite prevents basic verification (for example, project cannot build, test environment/runtime is unavailable, dependency conflict prevents testing, or CI is fundamentally broken). Explain the blocker and evidence.

Report measured counts/metrics, not estimates. Label unavailable metrics `N/A` with a reason and nearest useful proxy. Include failing/flaky checks, existing debt, risks, CI status, and any follow-up. A green build alone is not READY. Finish with files changed and `git status` / `git diff --stat` when available.