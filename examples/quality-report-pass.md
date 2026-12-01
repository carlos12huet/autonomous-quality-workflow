# Quality Report example · PASS

Fictional measurements for the [NORMAL catalog filter scenario](feature-normal.md). The counts below are illustrative and record no actual runs.

**Scope and risk.** Validate page-size input in an existing public catalog. NORMAL. Example project uses TypeScript/Next.js. Review confirmed the existing response contract and no change to access rules.

| Applicable evidence | Example result |
| --- | --- |
| Behavior and integration | PASS · 8 focused checks and 12 affected regression checks. Covered default, limits and invalid inputs. |
| Changed coverage | PASS · 94% changed lines and 90% changed branches for the validation and request changes. |
| Lint, static and build | PASS · Zero lint errors and zero new static findings. Build passed. |
| Security and architecture review | PASS · Validation follows the existing boundary. The reviewed scope has zero unresolved high or critical findings and zero new architecture violations. |
| E2E and mutation | N/A · The scoped validation is covered at the request boundary. No changed browser journey or logic requiring mutation was identified. |
| Final review and CI | PASS · Example reviewer checked contract and boundary cases. Required CI finished successfully in the fictional run. |

**Efficiency Report.** 4 minutes of wall time, zero retries. Reused the valid focused result during certification. Ran affected integration and coverage after adding the boundary tests. Budget PASS.

**Final status · PASS.** All applicable required gates have example evidence for the stated scope.
