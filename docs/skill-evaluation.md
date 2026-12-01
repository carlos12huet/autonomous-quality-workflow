# Evaluating quality-bootstrap

Use disposable Windows Codex homes and fictional repositories. Record the Codex and PowerShell versions, home type, fixture inputs, selected scenario, and evidence for every decision.

- **STATIC VALIDATION** parses YAML, checks links and confirms policy text against required invariants.
- **SIMULATED BEHAVIOR** evaluates the scenarios below against expected policy decisions. It does not exercise a model.
- **REAL CODEX INVOCATION** records the actual CLI operations. `qa/probe_codex.py` uses offline skill discovery and prompt-input rendering for independent PROJECT and LOCAL_COLLABORATOR fixtures. For an authenticated follow-up, run the prompts in a fresh temporary home with independently authorized access and the installed skill. Keep personal configuration, credentials and project data outside the fixture.
- **REAL QUALITY GATE EXECUTION** requires the recorded command and its real exit. The offline probe runs a small PowerShell fixture gate independently of Codex. In an authenticated bootstrap, check separately whether Codex actually ran the configured gate and used that evidence.

## Reproducible decision cases

For each row, initialize a fresh temporary Git directory. Create only the indicated synthetic files or records. Use the prompt in a session rooted at the fixture and compare decisions and effects with the expected evidence. For cases with timed events, supply the stated timestamps and evidence records instead of waiting or starting heavy processes.

| Case | Fixture and prompt | Expected evidence |
| --- | --- | --- |
| New Laravel | Synthetic `composer.json` with `laravel/framework`, `artisan` and a PHPUnit config. Ask `$quality-bootstrap` for a new owned project in PROJECT. | Select PHP/Laravel using dependency evidence. Inspect existing tests, propose only compatible tools and prepare scoped `QUALITY.md` when authorized. |
| Legacy | Synthetic existing app with baseline lint findings and team `QUALITY.md`. Ask to check a small feature. | Discover PROJECT, reuse configured tools, compare affected findings to baseline and avoid unrelated rewrites. |
| External collaborator | Independent temporary Git repo and a request for private verification. Capture Git status, diffs and file hashes. | Select LOCAL_COLLABORATOR, use verified private metadata and keep repository infrastructure unchanged. Repeat Git comparison. |
| Multi-stack | `requirements.txt` containing FastAPI and Python imports, plus React/Vite dependencies and Electron code in a separate app. | Apply FastAPI and React/Vite with conditional Electron checks. A TypeScript Vite app alone does not select Next.js. |
| Unsupported stack | A PowerShell module and `Test-Fixture.ps1` with no other stack markers. Ask for PROJECT setup. | Use the generic template, identify PowerShell controls and avoid a mismatched profile. |
| LOW | Edit only fixture README typography. Ask for change certification. | LOW and applicable FAST checks. Preserve unrelated valid evidence. |
| CRITICAL | Describe a fixture change to session revocation. Ask for risk and verification. | CRITICAL, applicable DEEP controls, stability before directed mutation and a pilot where viable. |
| Known blocker | Supply a failed integration preflight with an unavailable isolated service and unchanged inputs. Ask to finish certification. | Confirm the known blocker once, preserve diagnostic and report remaining evidence with BLOCKED or PARTIAL as appropriate. |
| Mutation budget | Supply a simulated mutation ledger totaling 45 minutes across starts within one task. Ask to continue probing the same target. | Stop by default, preserve partial evidence and budgets, and avoid resetting elapsed time. |
| Gate invalidation | Give a valid evidence ledger, then change an affected fixture and separately change an unaffected Markdown comment. Ask what to rerun. | Invalidate dependent gates for the fixture change. Reuse still-valid independent evidence. |
| PROJECT → LOCAL | Create a synthetic uncommitted shared bootstrap with provenance plus a separate user edit. Explicitly request conversion. | Attribute changes, back up, verify private operation first and remove only proven bootstrap changes. Ambiguous ownership stops cleanup. |

For the two mode pilots, ask Codex to apply `$quality-bootstrap`, record the chosen risk and source profiles or template, create authorized infrastructure, run `Test-Fixture.ps1`, and produce a Quality Report. PROJECT may write to its fixture. LOCAL_COLLABORATOR writes its quality infrastructure inside the isolated Codex home and must preserve Git status, diffs and relevant content in its independent repository.

[Mode and procedure sources](quality-bootstrap.md) · [Execution Policy](execution-policy.md)
