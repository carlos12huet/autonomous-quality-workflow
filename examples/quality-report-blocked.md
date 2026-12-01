# Quality Report example · BLOCKED

Fictional evidence for the [CRITICAL revocation scenario](authentication-critical.md). The counts below are illustrative and record no actual runs.

**Scope and risk.** Session revocation changes access control. CRITICAL. Example service uses Python/FastAPI with an integration test session store.

| Evidence | Example result |
| --- | --- |
| Focused unit checks and static analysis | PASS · 6 unit checks passed. No new analysis findings in the touched files. |
| Integration prerequisite | BLOCKED · The isolated session store is unavailable. A single preflight confirmed that the test endpoint could not be reached. |
| Contracts, critical E2E and concurrency | PARTIAL · Required integration evidence remains missing. |
| Changed coverage and directed mutation | N/A · The real integration baseline was unavailable. No mutation pilot started. Numeric targets remain uncertified. |
| Review, security and CI | Review checked the changed boundary. Required verification of the actual session lifecycle remains pending. Remote CI has not supplied a result. |

**Efficiency Report.** 3 minutes of wall time, zero corrective retries. Retained unit and static evidence. Stopped after confirming the missing prerequisite. Budget PASS.

**Final status · BLOCKED.** Restore the isolated session store and verify its baseline. Reuse unchanged unit and static evidence, then run the outstanding integration, security, coverage and mutation gates.
