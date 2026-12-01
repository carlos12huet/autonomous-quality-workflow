# TypeScript / React / Next.js Quality Profile

## Detection markers
Inspect `package.json`, lockfile, `tsconfig.json`, Next configuration and dependencies, React usage, app/router structure, and existing test setup. Apply relevant React/TypeScript controls even when Next.js is absent; do not assume Next features without evidence.

## Unit and component testing
- Reuse Vitest or Jest already configured; do not introduce the other without a reason.
- Test component behavior, hooks, accessible interaction, loading/error/empty states, and API boundaries rather than implementation snapshots.

## Type, lint, and build
Use the repository's TypeScript settings and typecheck command; strengthen toward strict checking when compatible and in scope. Reuse ESLint and existing formatter. Verify the production build when relevant.

## Next and browser boundaries
For applicable changes, test API routes, server actions, SSR/server behavior, client/server boundaries, hydration, caching, and error handling. Check accessibility for important interfaces. Use Playwright for critical E2E flows; use focused visual regression when visuals matter.

## Tooling options (only if already present or justified within project scope)
- Mutation: StrykerJS targeted at changed business logic.
- BDD: Cucumber.js for useful business scenarios.
- Security: dependency scanning and compatible SAST; review XSS, CSRF, unsafe server actions, secrets, access control, and untrusted input.

## Risk hotspots
Authentication/session boundaries, server/client secret leaks, authorization in routes/actions, hydration mismatch, API contracts, untrusted HTML, dependency changes, caching, and payment/order flows.

## Commands
Discover exact scripts and package-manager commands from manifests, lockfile, project docs, and CI. Do not assume npm if the repo uses pnpm/yarn/bun. Report missing tooling as `N/A`/`PARTIAL` with a reasonable proxy.