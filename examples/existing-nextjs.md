# Existing Next.js project with legacy findings

A team maintains a fictional internal catalog. The actual package dependencies and framework configuration confirm Next.js. Existing CI and a project `QUALITY.md` establish the PROJECT setup.

**Request for Codex**

> Inspect the existing Next.js commands and legacy findings. Use the configured project tools to verify a new catalog search filter. Record the baseline, apply the changed-code gates and preserve unrelated user work.

Record current lint and static findings with the actual command and scope. Retain the baseline for unchanged code and ratchet findings relevant to the filter. Classify the filter as NORMAL if inspection confirms it does not affect access controls or other critical behavior. Run targeted behavior tests during development, then applicable integration, coverage, build and regression checks. Keep a pending remote CI result visible in the report. [Next.js profile](../quality/profiles/typescript-next.md) · [Quality Policy](../docs/quality-policy.md)
