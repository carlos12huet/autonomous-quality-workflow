# Autonomous Quality Workflow v0.1.0-alpha.1

**Draft · Experimental Windows prerelease**

AQW provides risk-based quality and execution policies, six technology profiles, a Codex bootstrap skill and a Windows installer that checks payload integrity and managed-file ownership. The internal package version is `0.1.0`. The proposed Git tag is `v0.1.0-alpha.1`. AQW's original content is licensed under [MIT](../LICENSE).

## Verified scope

Historical Windows CI passed all three jobs. Windows PowerShell 5.1 and PowerShell 7 each passed **28 installer tests**, with zero failed or skipped, including file symlinks and byte-reproducible manifest generation. All **25 Python tests** passed. PowerShell 7 measured **92.76% of instrumented lines**. Structural validation, the 19 manifest hashes, static analysis with zero unaccepted findings, and the secret scan with zero findings passed. AQW-007 (matrix shell selection), AQW-008 (manifest line endings) and AQW-009 (installer gate exit status) are **FIXED**.

These are results from the previously certified development candidate. The distribution repository's first commit requires its own GitHub Actions result. The installer certification covers the tested Windows environments. The six profiles describe applicable controls for participating projects.

## Pilot limits

Authenticated Codex discovered and invoked the skill. PROJECT created its quality configuration. The continuation's mapped gate remains **BLOCKED** by the observed Windows execution policy, and the external verifier was denied read access to `QUALITY.md`. LOCAL_COLLABORATOR passed its in-session gate and independent Git cleanliness checks. External access to the private workspace records remains blocked, leaving that pilot **PARTIAL**. Context Mode independence was verified offline.

AQW-004 remains **PARTIAL** and AQW-006 remains **OPEN**. Formal branch coverage, campaign MSI and Covered MSI remain **UNVERIFIED**. Overall **Quality remains PARTIAL**. Public prerelease requires explicit risk acceptance and publication authorization. [Known issues](../docs/known-issues.md) · [Publication plan](PUBLICATION.md)
