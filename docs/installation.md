# Installation

The installer was verified with Windows PowerShell 5.1 and PowerShell 7.6.9 on Windows. Run commands from the AQW package directory with ordinary write access to the intended Codex home. See the [candidate notes](../release/NOTES-v0.1.0-alpha.1.md) for the scope and limits of the installer tests.

## Install and check

```powershell
.\install.ps1 -WhatIf
.\install.ps1
.\install.ps1 -WhatIf
```

Review the first plan before applying changes. Use `-CodexHome 'C:\Sandbox\Codex local'` on every invocation if you want to select an alternate home. The parameter takes precedence over `CODEX_HOME` and `%USERPROFILE%\.codex`. Select a drive-absolute path whose parent already exists. `-WhatIf` previews the plan without writing destination files, backups or state.

The installer checks the SHA-256 of all 19 manifest entries before applying an install or update. After installation, review the committed receipt in `.aqw/transaction.json`, the matching version and file records in `.aqw/state.json`, and the single managed AQW block in `AGENTS.md`. The last preview above should report the installed version and `AQW is already in the requested state.` when run with the same package and destination. A preview against an empty home shows proposed creates even though it leaves the home unchanged.

## Update and uninstall

| Goal | Preview | Apply |
| --- | --- | --- |
| Update an owned installation from the updated package | `.\install.ps1 -Update -WhatIf` | `.\install.ps1 -Update` |
| Remove the managed installation | `.\uninstall.ps1 -WhatIf` | `.\uninstall.ps1` |

Each apply command also supports `-Confirm`. Updates reject downgrades and conflicts with locally modified files. The installer detects a manual AQW section in `AGENTS.md`, and legacy adoption requires a separate decision outside the installer. Uninstall preserves external instructions and modified managed files. When it removes only part of an installation, it reports the remaining entries and returns a nonzero exit code. Reuse the same destination for every operation.

See the [Spanish Windows guide](WINDOWS-INSTALL.md) for backups and [troubleshooting](troubleshooting.md) for transaction recovery. After installation, use the [bootstrap guide](quality-bootstrap.md) to choose how to configure a project.
