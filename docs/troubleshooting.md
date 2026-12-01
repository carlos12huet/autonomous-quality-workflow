# Troubleshooting

| Symptom | What to inspect |
| --- | --- |
| Preview reports a file that AQW does not own | Confirm the intended Codex home. An existing filename or identical file content does not establish ownership. Review the conflict before applying anything. |
| AQW instructions already exist manually | Review the existing `AGENTS.md` and determine who owns its instructions. A legacy heading or an orphaned managed block requires manual resolution. |
| Installer rejected a path | Use a drive-absolute Windows path whose parent exists. Reparse points, aliases and ambiguous filesystem names are rejected. |
| Payload hash mismatch or missing file | Check `install-manifest.json` against the package contents. Use an intact package. Regenerate the manifest only after an intentional edit to the package. |
| Update reports a modified managed file | Compare the current file or block with the recorded version and any backup. Preserve the local edit while deciding how to reconcile it. |
| Ownership state does not match its transaction receipt | Preserve the current files. Compare the active receipt and archived transaction history to the current state hash. Older receipts can be checked when their inventory proves the state hash. Resolve an unverifiable receipt before continuing. |
| Uninstall exited with preserved files | Read the diagnostic and the remaining `.aqw/state.json` records. Verify what is safe to retain or reconcile before retrying. |
| `prepared` or `rollback-partial` in the latest transaction | Pause additional operations. Inspect `.aqw/transaction.json` and its backup receipt, compare current hashes against the before and after values, and preserve concurrent edits. Resolve the incomplete transaction before attempting another operation. |
| Codex cannot resolve a requested quality level | Check `QUALITY.md` or the verified private binding for exact commands and dependencies. If a runner lacks required support, report the tooling gap and use valid evidence already available. |
| A required gate is blocked | Confirm the prerequisite once and preserve the diagnostic. Report the affected gate and next step. A passing local test does not establish a remote CI result. |
| Bootstrap pilot reports a missing tool | Run `python .\qa\bootstrap_pilot.py doctor` in the same terminal. Check Python 3.11+, PowerShell 7, Git and the temporary directory. After correcting the prerequisite, reuse an available pilot with `verify --root`. |
| Codex Desktop opens but the pilot cannot find CLI | Use the native `codex.exe` discovered by `doctor`, or provide its absolute path with `--codex` or `AQW_CODEX_CLI`. A Desktop GUI or an unrecognized npm shim needs the native CLI path. [Pilot guide](bootstrap-pilot.md) |

See [installation and checks](installation.md), [privacy and security](privacy-and-security.md), and the [execution policy](execution-policy.md).
