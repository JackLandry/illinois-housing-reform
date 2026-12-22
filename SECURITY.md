# Security Policy

## Reporting a vulnerability

If you discover a security issue in this project, please report it privately rather than opening a public issue. Use GitHub's **Private vulnerability reporting** (the "Report a vulnerability" button under the repository's Security tab) when available.

Please include enough detail to reproduce the issue. We will acknowledge the report and respond as the challenge timeline allows.

## Handling of secrets

Keep credentials out of source files and generated outputs. Verify scanning and push protection using the [release checklist](docs/REPO_SETUP_GUIDE.md). If a credential is ever committed, it must be rotated (invalidated) immediately — removing it from history alone is not sufficient once it has been pushed.
