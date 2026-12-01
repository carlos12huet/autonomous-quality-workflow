# Java / Spring Quality Profile

## Detection markers
Inspect Maven (`pom.xml`) or Gradle (`build.gradle`, `build.gradle.kts`), plugins/dependencies, source structure, and tests. Apply this profile only when Spring dependencies or configuration confirm Spring; plain Java may need a future dedicated profile.

## Testing
- Reuse the established framework; JUnit 5 is the reference for new/current projects where compatible.
- Use Spring Boot Test for Spring application boundaries.
- Cover services, repositories, controllers, Spring Security, transactions, persistence, external APIs, messaging, and concurrency as applicable.
- Use Testcontainers when it materially improves integration fidelity and matches existing project practice.

## Tooling options (only if already present or justified within project scope)
- BDD: Cucumber JVM for business behavior.
- Mutation: PIT targeted at changed High/Critical logic.
- Static: SpotBugs, Checkstyle, or equivalent project tools.
- Security: SAST and dependency analysis.

## Risk hotspots
Spring Security rules, transaction propagation, persistence constraints, external API resilience, message duplication, concurrency, deserialization, and schema migration compatibility.

## Commands
Discover exact Maven/Gradle wrapper commands and profiles from the project and CI. Prefer wrappers committed by the repository. Do not add competing frameworks or global tools without a documented need.