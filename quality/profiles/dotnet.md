# .NET / C# Quality Profile

## Detection markers
Inspect `*.csproj`, `*.sln`, SDK/target frameworks, dependencies, source layout, and test projects. Confirm ASP.NET, EF Core, and other components from actual references.

## Tests
Reuse xUnit, NUnit, or MSTest as established by the solution. Cover unit behavior and integration boundaries. For applicable work, exercise ASP.NET endpoints, authorization, dependency injection, EF Core persistence, migrations, transactions, and concurrency.

## Tooling options (only if already present or justified within project scope)
- BDD: Reqnroll when business scenarios benefit from Gherkin.
- Mutation: Stryker.NET targeted at High/Critical changed logic.
- Static analysis: Roslyn analyzers and existing solution analyzers.
- Formatting: `dotnet format` using the project's configuration.
- Security: CodeQL/SAST-compatible analysis and dependency scanning.
- E2E: Playwright when a browser journey is in scope.

## Risk hotspots
ASP.NET authorization policies, identity, over-posting, DI lifetimes, EF Core query behavior, migrations/data integrity, transaction boundaries, async cancellation, and concurrency.

## Commands
Discover exact `dotnet` commands, configuration, and solution/project scope from the repository and CI. Do not introduce another test framework without justification or install tools globally.