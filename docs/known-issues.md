# Known issues

These observations apply to the experimental Windows candidate for AQW 0.1.0. See the [release notes](../release/NOTES-v0.1.0-alpha.1.md) for the scope of installer certification.

## AQW-004 · Windows sandbox-generated files cannot be independently verified

**Status PARTIAL.** In PROJECT mode, an authenticated session generated `QUALITY.md`. An independent check confirmed that the file existed and its size matched the recorded write. External reading returned access denied, so the independent verifier could not compare the file contents byte for byte.

In LOCAL_COLLABORATOR mode, the session read `metadata.json` and `QUALITY.local.md`, calculated SHA-256 hashes, verified the repository binding and passed its gate. An independent check confirmed unchanged Git status and tracked file hashes. External reads of the two private files returned access denied.

The observations establish a Windows access boundary between the writing session and the independent verifier. The effective ACL entry or identity difference remains unresolved. Compare sanitized evidence in an isolated fixture and use read-only inspection where already permitted. Close when an authorized independent verifier can match the recorded hashes in both modes and verify the LOCAL_COLLABORATOR binding while Git remains clean, or when an alternative independent verification method is documented and accepted.

## AQW-006 · PROJECT quality gate blocked by PowerShell execution policy

**Status OPEN.** The authenticated PROJECT continuation generated `QUALITY.md` and a Quality Bootstrap Report. The fixture script parsed without errors. The shell had Windows PowerShell 5.1 under `Restricted` and `pwsh.exe` was unavailable in that shell. The mapped gate failed while loading the script. An earlier PowerShell 7 execution passed in a separate context.

In the gate environment, use read-only runtime and execution-policy diagnostics. Use an already approved host and runtime for the mapped gate. Close when the command recorded in `QUALITY.md` executes successfully in the PROJECT pilot context and the report records the runtime, command and exit code.

## Other pending checks

The historical Windows CI passed the file-symlink and manifest reproducibility cases in both PowerShell editions. Formal branch coverage, campaign MSI and Covered MSI remain unverified. **Quality remains PARTIAL.**
