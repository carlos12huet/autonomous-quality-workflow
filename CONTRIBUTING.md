# Contributing to AQW

Before changing the workflow, read the [architecture](docs/architecture.md), the relevant [policies](quality/README.md) and the [roadmap](docs/ROADMAP.md). Scope a proposed change to an observable outcome and describe how you will verify it.

## Preparing a contribution

- Keep operational requirements in the canonical policies and use the guides to explain behavior. Link to canonical text for exact rules.
- Add or change a technology profile using the [template and authoring guide](docs/creating-technology-profiles.md). Document detection, boundaries and any unmeasurable gates.
- For installer changes, check the Windows plan and rollback in isolated Codex homes. Use the existing Pester suite where relevant. Keep `VERSION` and the manifest aligned and regenerate hashes after an intentional payload change.
- Explain what was executed, what came from earlier evidence, and which checks or platforms remain unverified. Use fictional examples and remove client details, private paths and secrets.
- Describe compatibility and any migration in the [changelog](CHANGELOG.md) and follow the [version policy](docs/versioning.md).

Report vulnerabilities privately as described in [SECURITY.md](SECURITY.md).

## Rights and licensing

AQW's original content is licensed under [MIT](LICENSE). For proposed third-party material, identify the source, scope, license and required attribution. Obtain missing permission and preserve applicable notices before inclusion. [Provenance](release/PROVENANCE.md)

Technology tools are referenced by name and run in their own environments. Context Mode is linked as a separate project under its upstream terms. AQW does not bundle its code. [Optional integration](docs/context-mode.md)
