# Changelog

## 0.1.0 · Early Release · Unreleased

- Extracted the installed AQW policies, profiles, template, bootstrap skill and modular procedures.
- Extracted the AQW section of the global instructions and defined the future installation payload.
- Generalized private examples and documented Context Mode as optional.
- Added the Windows PowerShell installer and uninstaller, SHA-256 payload validation, ownership tracking, transaction backups and isolated Pester tests in WO-0002.
- Documented installation verification, risk-based workflows, private collaboration and the optional Context Mode integration in WO-0003.
- Added bilingual READMEs, fictional adoption and reporting examples, contribution and security policies, and a semantic versioning policy.
- Bound installer ownership to transaction receipts, preserved concurrent journal edits, and added Windows quality checks and CI in WO-0004.
- Prepared the private review package, an authenticated bootstrap pilot procedure and prerelease notes in WO-0005.
- Prepared the experimental Windows release candidate with the approved MIT license, public pilot limitations and isolated pilot helper tests in CI.

- Fixed AQW-007 (matrix shell selection), AQW-008 (manifest LF preservation) and AQW-009 (explicit installer gate exit code). Historical Windows CI passed both installer editions, all Python helper tests and the distribution checks.
- Documented the remaining Windows pilot limits under AQW-004 and AQW-006. Quality remains PARTIAL.

See the [versioning policy](docs/versioning.md) for compatibility and version increments and the [publication checklist](release/PUBLICATION.md) for pending release gates.
