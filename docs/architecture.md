# Architecture

AQW has four layers with different responsibilities.

| Layer | What it does | Evidence it can supply |
| --- | --- | --- |
| Agent policy | The installed AQW instructions, base policy, risk model, execution policy and selected profiles guide the agent's decisions. | A check plan and a record of the chosen risk, gates and exceptions. |
| Windows package scripts | PowerShell validates the declared payload, plans changes, checks file ownership, manages the AQW block in `AGENTS.md`, backs up changes and verifies the written files. | A dry-run plan, an ownership manifest, transaction receipts and rollback status. |
| Repository bootstrap | `$quality-bootstrap` inspects project dependencies and existing tooling. Within its authorization it may configure project-local or private tools, exact command mappings and scripted gates. | A setup report and project-specific verification commands. |
| Project execution | The configured tools or CI execute tests, coverage, mutation, analysis and other applicable checks. | Exit codes, reports, scope, versions, timing, and CI status where available. |

The [installation manifest](../install-manifest.json) declares 18 file copies and the managed instruction merge. The [policy index](../quality/README.md) identifies the policy loading order. PROJECT uses shared repository configuration. LOCAL_COLLABORATOR uses a verified private binding. The [execution infrastructure reference](../skills/quality-bootstrap/references/execution-infrastructure.md) defines expectations for compatible runners that bootstrap may configure.

The package itself runs installation checks. Written agent rules guide decisions and reporting. A runner can enforce a particular gate through its exit status when configured and invoked. Reviewers still assess the appropriateness of the gates and the resulting evidence. [Installation scope](installation.md)
