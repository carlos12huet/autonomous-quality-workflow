# New Laravel project in PROJECT mode

A team owns a new application for tracking fictional inventory. Its manifests and source confirm PHP and Laravel. The team authorizes a shared quality bootstrap.

**Request for Codex**

> Use `$quality-bootstrap` in PROJECT mode. Confirm the Laravel dependencies, inspect existing checks and explain each proposed quality file. Add only the shared tooling we need and record the exact project commands in QUALITY.md.

Start from the [shared template](../quality/templates/QUALITY.md). Reuse the project's existing Pest or PHPUnit setup if available. Select compatible static, lint and security tools using the [PHP/Laravel profile](../quality/profiles/php-laravel.md). If the application already contains migrations, confirm the test database can be rebuilt or rolled back safely before running database checks.

Capture the applicable baseline and the actual exit codes. Document the runner's checks and scope. Add shared CI only within authorization. Keep any unavailable measurements visible in the bootstrap report. [PROJECT procedure](../skills/quality-bootstrap/references/project-mode.md)
