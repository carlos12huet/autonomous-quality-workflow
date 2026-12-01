# Versioning

AQW uses `MAJOR.MINOR.PATCH` as its versioning policy. The user-facing contract includes installer commands and flags, the manifest and ownership formats, supported upgrade behavior, and documented policy semantics that downstream projects depend on.

- Use a **patch** for a backward-compatible correction.
- Use a **minor** for compatible additions. During the initial `0.x` development period, also use a new minor for intentional breaks and document their impact explicitly.
- From **1.0** onward, use a new **major** for incompatible changes to the public contract.
- Keep published version contents immutable. Document migrations, affected platforms and specific verification gaps in the changelog.

The current PowerShell installer accepts only a numeric three-part version. Keep [VERSION](../VERSION) and the [distribution manifest](../install-manifest.json) aligned. Regenerate hashes after intentional payload changes. The development package is `0.1.0`. [Semantic Versioning 2.0.0](https://semver.org/)

An experimental Git tag such as `v0.1.0-alpha.1` and the GitHub prerelease flag can describe a build whose installer version remains `0.1.0`. See the [publication plan](../release/PUBLICATION.md).
