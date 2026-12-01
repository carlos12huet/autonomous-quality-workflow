# AQW project quality

**Mode PROJECT.** The project owns and versions this quality infrastructure. The stack is Windows PowerShell 5.1 and 7, .NET filesystem APIs, Python for repository validation, Markdown, JSON, YAML and GitHub Actions. AQW has no PowerShell technology profile. Use the [profile template](quality/profiles/_template.md) with the controls below and inherit the [base policy](quality/policies/base-quality-policy.md), [risk levels](quality/policies/risk-levels.md) and [execution policy](quality/policies/execution-policy.md).

## Risk and acceptance

Installer changes affecting file ownership, transaction state, paths, permissions or deletion are CRITICAL. Verify clean installation, idempotence, update, uninstall, rollback, backup integrity, preserved user content, conflicting or unsafe paths, dry-run and state integrity. Changes to documentation alone are usually LOW. Treat any evidence of a gap as a distinct finding and report the actual result.

## Command mappings

Run from the repository root. For structural validation and secrets, install `qa/requirements.txt` into an isolated Python environment. Use `Save-Module` to provision Pester 4.10.1 and PSScriptAnalyzer 1.24.0 into a temporary module directory. The [workflow](.github/workflows/quality.yml) records exact dependency pins, checksum and runner configuration.

| Level | Command and evidence |
| --- | --- |
| FAST | `python qa/validate.py` checks the distribution, Markdown, skills, policies and workflow structure. Add native PowerShell parsing and a final diff review for affected files. |
| NORMAL | FAST plus `pwsh -NoProfile -File qa/Test-Installer.ps1 -PesterManifest <module-manifest> -EvidenceDirectory reports/wo4/pwsh -Coverage` and `powershell -NoProfile -File qa/Test-Installer.ps1 -PesterManifest <module-manifest> -EvidenceDirectory reports/wo4/powershell`. Point both commands at the temporary `Pester/4.10.1/Pester.psd1`. |
| NORMAL static | `pwsh -NoProfile -File qa/Invoke-Static.ps1 -AnalyzerManifest <module-manifest> -EvidenceDirectory reports/wo4`. Use the absolute manifest path for `PSScriptAnalyzer/1.24.0/PSScriptAnalyzer.psd1`. |
| DEEP security | `python qa/scan_secrets.py --gitleaks <exe> --report reports/wo4/secrets.json` with the official Gitleaks 8.24.3 executable and the archive checksum declared in CI. Review the affected filesystem boundaries and use targeted Pester cases. |
| DEEP Codex discovery | `python qa/probe_codex.py --codex <exe>`. Installs in a clean home, uses the real Codex binary to list skills and render prompt input, and executes an independent fixture gate. It sends no model requests. |

The analyzer enables built-in Error and Warning rules. [Exceptions](qa/analyzer-exceptions.json) match a specific warning, file and symbol, and leave the finding visible in the report. The installer gate enforces at least 90% aggregate instrumented lines when coverage is requested. Pester exposes command and instrumented line evidence. Record formal branch coverage as UNVERIFIED when unavailable and retain the changed-branch target of 85%. Retain the policy targets of MSI ≥80% and Covered MSI ≥90% for an applicable campaign. A targeted mutation sample proves only detection of the selected changes.

Use the [Skill cases](docs/skill-evaluation.md) to review decisions independently of installer behavior. Record fixture identity, real gates separately from simulations, evidence freshness and elapsed wall time. Evidence belongs under ignored `reports/`. GitHub Actions is independent of local certification.
