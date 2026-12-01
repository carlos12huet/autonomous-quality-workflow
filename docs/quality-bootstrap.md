# Quality Bootstrap

`$quality-bootstrap` is the Codex skill for setting up quality infrastructure. The Windows installer makes the skill and the policies available to Codex. Once working in a target repository, ask the skill to inspect the real tooling, identify all stacks and explain the proposed mode before modifying infrastructure. [Skill definition](../skills/quality-bootstrap/SKILL.md)

## Choose a mode

For explicit shared setup, use PROJECT and record team commands in `QUALITY.md`. Changes to dependencies, configuration and CI follow project conventions and the authorized scope. For private contributor setup, use [LOCAL_COLLABORATOR](local-collaborator-mode.md). When intent is ambiguous in an existing shared repository, inspection can proceed before choosing a mode for any changes.

For routine work, a repository `QUALITY.md` identifies PROJECT. Otherwise, look for a verified private workspace binding. If both exist, PROJECT is the discovered default. Explicit local intent can use private infrastructure while preserving shared config. Discovery by itself does not authorize setup or migration.

## Prepare and verify

- **New project.** When setup is in scope, initialize applicable conventions and command mappings using the [QUALITY.md template](../quality/templates/QUALITY.md) and matching profiles.
- **Existing or legacy project.** Inspect actual manifests, test configuration and CI. Reuse working tools, capture baseline findings and add only justified controls within scope. Report incompatible runners as `QUALITY INFRASTRUCTURE UPDATE AVAILABLE` and keep applying the daily policy to authorized work.
- **Results.** Record the mode, detected profiles, gaps, existing and added controls, and measured baseline evidence. `READY` requires applicable baseline evidence. Record unavailable controls, blockers and cleanliness separately.

Use the [PROJECT procedure](../skills/quality-bootstrap/references/project-mode.md), [local procedure](../skills/quality-bootstrap/references/local-collaborator.md) and [execution infrastructure reference](../skills/quality-bootstrap/references/execution-infrastructure.md) for implementation detail.
