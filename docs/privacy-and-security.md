# Privacy and Security

The Windows package verifies hashes and ownership, rejects unsafe paths and reparse points, writes backups before changing managed files and records a transaction result. SHA-256 checks payload integrity against the included manifest. Trust in the source of the package must come from a separate provenance decision. [Installation scope](installation.md)

- **Local state and recovery.** Keep `.aqw/state.json`, transaction receipts and backups in the intended Codex home. An AGENTS backup may contain unrelated private instructions. Keep access restricted and avoid sharing raw receipts or backups.
- **Private project evidence.** Keep LOCAL_COLLABORATOR reports, baselines, metadata and private tooling in the verified workspace by default. Redact credentials, local paths and private repository or client identifiers before sharing any sample.
- **Scope of the installer.** The manifest specifies the managed files. Context Mode, settings such as `config.toml`, other skills and project workspaces are outside that scope.
- **Edits and interruptions.** Preserve locally modified managed files. If a transaction stops during writes, use the saved receipt and hashes to check what changed. The operation lock coordinates AQW processes. Protect the destination from concurrent untrusted writers.

Read the [reporting policy for vulnerabilities](../SECURITY.md) before submitting details.
