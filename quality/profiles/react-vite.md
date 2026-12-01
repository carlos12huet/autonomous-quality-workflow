# Technology Quality Profile: React / Vite

## Profile name
React frontend built with Vite, in JavaScript or TypeScript. Electron desktop checks are included conditionally; Electron does not require a separate profile.

## Detection markers
- Inspect `package.json`, the active package lockfile, React dependencies/imports, Vite dependencies/configuration (`vite.config.*`), and `js/jsx/ts/tsx` source.
- Select this profile when both React and Vite are evidenced. It applies to JavaScript and TypeScript; do not require TypeScript.
- Detect TypeScript from `tsconfig.json`, TypeScript dependency and `.ts/.tsx` source; run type-checking only for TypeScript projects.
- Detect Electron from declared dependencies, `electron` entry/build scripts, or main/preload configuration. When present, apply the Electron controls below within this profile; do not create an Electron profile.
- Inspect the existing test, lint, build, E2E, accessibility, packaging, and CI configuration before changing anything.

## Unit testing
- Reuse Vitest or Jest already established by the project. Prefer Testing Library for user-observable component behavior, hooks, contexts, routing, forms, loading/error/empty states, and API-client boundaries.
- Keep tests resilient to markup refactors; avoid assertions on private component internals or broad snapshots.
- Use the project's browser-like test environment and existing setup/fixtures.

## Integration testing
Test component-to-context/router/API-client boundaries and real app behavior where useful. For Electron, test the main/preload/renderer boundary and IPC contracts with the project's supported harness. Isolate filesystem, OS, network, and native integrations; do not assume a browser-only test verifies packaged desktop behavior.

## BDD
Use Cucumber.js only when important user/business behavior benefits from executable scenarios and reuse an existing setup. Avoid trivial or implementation-focused features.

## E2E
Use Playwright for browser-critical journeys when already configured or justified, including routing, forms, API-backed flows, and accessibility-critical interactions. For Electron, choose a compatible desktop E2E harness already present; verify packaged/build behavior when the change affects distribution. Keep E2E focused on critical user journeys.

## Mutation testing
Consider StrykerJS for changed business logic, reducers, validation, permissions, or critical client utilities at High/Critical risk. Target affected files/modules; investigate survivors rather than adding score-only tests.

## Static analysis
Use the existing lint/static-analysis configuration. If TypeScript is present, run the project's type checker and respect its established strictness; do not convert a JavaScript project to TypeScript as part of quality bootstrap.

## Formatting / lint
Reuse ESLint and the configured formatter. Respect the package manager and scripts in the repository. Do not add overlapping formatters/linters without a reason.

## Security
Use the package manager's dependency audit/scanner and existing SAST-compatible tooling. Review XSS, unsafe HTML, CSRF/API security, secrets, client/server exposure, authorization assumptions, untrusted data, dependency advisories, and unsafe Electron APIs. Security findings must follow the global policy.

## Architecture testing
Preserve clear boundaries between UI, hooks, contexts, routing, API clients, and application/domain logic. Check client/server boundaries for frameworks that introduce them. Keep Electron main, preload, and renderer privileges separated and expose only narrow, validated IPC APIs.

## Property testing
Consider property-based tests only for meaningful domain invariants in client-side calculations, parsers, validators, state transitions, money, ranges, dates, or conversions. Reuse an existing compatible library or justify a project-local addition.

## Performance
For relevant UI changes, inspect bundle impact, startup/render behavior, large lists, unnecessary network/render work, and responsiveness. Use measurements/budgets already defined by the project; do not add arbitrary thresholds.

## Database
The frontend profile normally has no database. If an Electron app persists local data, test schema/data migrations, integrity, encryption expectations, recovery, and safe test storage. Never run destructive tests against user data.

## Recommended CI gates
Run the existing package-manager install/lock check, lint, JavaScript tests, TypeScript type check when applicable, build, relevant coverage, dependency/security scan, and critical browser/Electron E2E according to risk. Ensure gate failures yield non-zero exit codes. Keep expensive mutation or E2E runs targeted/scheduled when needed and reuse existing CI workflows.

## Stack-specific risks
React state/context drift, routing guards, form validation, stale/error API states, accessibility regressions, XSS, bundle/runtime regressions, and lockfile/package-manager mismatch.

### Electron controls (when Electron is detected)
- Preserve and verify main/preload/renderer privilege boundaries.
- Keep `contextIsolation` enabled and `nodeIntegration` disabled for renderer content unless a documented, narrowly scoped compatibility reason requires otherwise; never weaken these settings just to simplify tests.
- Validate IPC channel names, payloads, sender/origin, authorization, and error handling. Expose narrow preload APIs; do not expose raw `ipcRenderer` or broad Node access.
- Review filesystem access, path traversal, external navigation, shell/process execution, remote content, secrets, and permission prompts. Apply a restrictive Content Security Policy where the app architecture supports it.
- Test desktop-specific IPC and lifecycle failure paths; check packaging/build outputs when relevant. Keep tests in a temporary fixture directory and never touch real user files.

## Commands
Discover exact commands from `package.json`, lockfile, Vite/Electron configuration, project docs, and CI. Use the repository's actual package manager (npm/pnpm/yarn/bun). Do not invent scripts or install global tools.

## Notes
React/Vite plus Electron remains one profile with conditional desktop gates. For a React/Vite frontend and a separate Python/FastAPI backend, load both `react-vite.md` and `python-fastapi.md` and combine applicable checks.