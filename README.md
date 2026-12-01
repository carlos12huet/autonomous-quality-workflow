# Autonomous Quality Workflow

**Risk-based quality engineering for AI coding agents.**

[Español](README.es.md) · [Documentation](docs/README.md) · [Examples](examples/README.md)

Autonomous Quality Workflow (AQW) gives coding agents a repeatable way to decide what evidence a change needs. It combines risk-based policies, technology profiles, guidance for reproducible quality infrastructure, and reports that show which checks actually ran. It helps teams avoid both under-testing sensitive changes and running every expensive check after a small edit. Reviewers still assess the change and the evidence.

## Quick start

From the package directory on Windows, use a writable Codex home. The installer was tested in Windows PowerShell 5.1 and PowerShell 7.6.9. Project checks also need the repository's actual runtimes, test tools and any services its checks depend on.

```powershell
.\install.ps1 -WhatIf
.\install.ps1
.\install.ps1 -WhatIf
```

1. Review the first plan for conflicts before applying it. The installer resolves the home from `-CodexHome`, then `CODEX_HOME`, then `%USERPROFILE%\.codex`.
2. With the same package and destination, the final preview should report the installed version and that AQW is already in the requested state. The managed block and `.aqw/state.json` provide additional evidence.
3. Open the target repository in Codex and invoke `$quality-bootstrap`. Tell the skill whether to use **PROJECT** for shared setup or **LOCAL_COLLABORATOR** for private verification.
4. Continue working with Codex normally. For example, ask it to identify the risk and verify a change using the recorded repository commands, then report the evidence and any blocked gates.

To upgrade an owned installation, run `.\install.ps1 -Update -WhatIf` followed by `.\install.ps1 -Update` from the updated package. To remove an installation, preview with `.\uninstall.ps1 -WhatIf` and apply with `.\uninstall.ps1`. Use the same `-CodexHome` when targeting an alternate home. The [installation guide](docs/installation.md) covers verification, ownership conflicts and recovery.

## Workflow and setup

**AQW** defines the policy. **`$quality-bootstrap`** is the Codex skill for inspecting and setting up repository-specific quality infrastructure. It selects a mode, discovers tooling and guides generation of exact commands and configuration where authorized. An existing setup can use the policies during ordinary work. For an initialized setup, ask Codex for `quality fast`, `quality normal` or `quality deep` to resolve and run its recorded commands. Those phrases are Codex requests.

| Mode | Use it when | Where quality infrastructure lives |
| --- | --- | --- |
| **PROJECT** | The team owns the repository and wants shared quality controls. | Repository `QUALITY.md` and authorized project tooling or CI. |
| **LOCAL_COLLABORATOR** | A contributor needs private verification in a shared or external repository. | A verified private workspace with `QUALITY.local.md` and `metadata.json`. A Git cleanliness check protects work already in the repository. |

For a new project, establish an applicable baseline as part of authorized setup. In a legacy project, record existing findings and ratchet new or changed work against the policy. Combine every applicable profile for distinct apps and services. React/Vite with TypeScript uses the React/Vite profile. A separate Next.js app adds the Next.js profile. Electron adds controls within React/Vite when detected.

Profiles cover [PHP/Laravel](quality/profiles/php-laravel.md), [TypeScript/Next.js](quality/profiles/typescript-next.md), [C#/.NET](quality/profiles/dotnet.md), [Java/Spring](quality/profiles/java-spring.md), [Python/FastAPI](quality/profiles/python-fastapi.md) and [React/Vite with conditional Electron controls](quality/profiles/react-vite.md).

## Risk, gates and evidence

Classify each change **LOW**, **NORMAL**, **HIGH** or **CRITICAL**. Select applicable tests, lint, analysis, build, coverage, security, architecture and critical end-to-end gates. The base targets include **90% changed-line coverage**, **85% changed-branch coverage**, **80% MSI** and **90% Covered MSI** when applicable. See the [quality policy](docs/quality-policy.md) and [risk levels](docs/risk-levels.md).

- **Development loop.** Use focused tests and affected checks while implementing.
- **Certification loop.** Once the change is stable, move through FAST, NORMAL and applicable DEEP checks. Start applicable mutation testing with a small pilot and focus on changed critical logic.
- **Efficiency.** Track time budgets and reuse evidence until its inputs or scope change. By default, a gate gets an initial run and up to two corrective retries, each based on new information. Mutation has a 30-minute cumulative warning and a 45-minute default interactive stop.
- **Quality Report.** Record risk, checks, scope, results, missing evidence, CI state and time. A `PASS` requires evidence for the applicable gates. See the [execution policy](docs/execution-policy.md) and [sample reports](examples/README.md).

## Current limits

The package implements installation and ownership checks. Project gates run through tooling that the project provides or that an authorized bootstrap configures. A configured gate is evidence only after it runs and produces a verifiable result. The installer is validated on Windows. It rejects manual AQW installations and modified managed files for update. [Context Mode](docs/context-mode.md) is an optional external integration. This Windows candidate is experimental. Historical Windows CI passed installer and distribution checks. Overall Quality remains PARTIAL. See the authenticated pilot limitations in [known issues](docs/known-issues.md) and the [draft release notes](release/NOTES-v0.1.0-alpha.1.md). AQW’s original content is licensed under [MIT](LICENSE).
