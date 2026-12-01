# Creating Technology Profiles

Start from the [profile template](../quality/profiles/_template.md). Profiles explain how a particular stack can satisfy the shared quality policy using project tools.

1. Define positive detection markers using dependencies, runtime and source or configuration. Include markers that rule out misleading filename matches.
2. Map relevant tests, static analysis, coverage, mutation, security, architecture and CI to compatible tools. Explain what to verify before selecting a command and which gates are conditional.
3. Identify stack-specific risks and what evidence the runner can produce. Apply inherited thresholds and document unavailable measurements or tooling gaps.
4. Describe overlaps with existing profiles and add the detection rule to the [policy index](../quality/README.md). If a profile is added to the distribution, coordinate its manifest entry and ownership compatibility. The current installer validates the existing 19-destination layout.

Combine applicable profiles across services and applications. A React/Vite frontend and FastAPI backend use both profiles. A React/Vite app implemented in TypeScript still uses the React/Vite profile for that app. A separate Next.js app adds its own profile. Apply Electron controls within the React/Vite profile only when Electron is detected. [Multi-stack example](../examples/multi-stack.md)
