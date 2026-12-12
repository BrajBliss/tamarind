# Contributing to Tamarind

Thanks for your interest in [Tamarind](https://github.com/BrajBliss/tamarind).

## How to Contribute (Collaborators-Only PRs)

Pull requests are currently restricted to repository collaborators (`collaborators_only`).

1. **Reach out first:** Open an [Issue](https://github.com/BrajBliss/tamarind/issues/new/choose) (use **Collaborator / PR Access Request**) or start a [Discussion](https://github.com/BrajBliss/tamarind/discussions) describing the bug, idea, or patch.
2. **Wait for approval:** Once added as a collaborator or aligned on the approach, branch off `main` (`feature/<short-name>`).
3. **Open a PR into `main`:** All PRs require passing CI (`Build & Unit Tests`) and owner approval before merging.

## Development & Tests

- **Platform:** Apple silicon (`arm64`), macOS 27+, Xcode Command Line Tools.
- **Build & run:** `./scripts/build-app.sh --install && open /Applications/Tamarind.app`
- **Unit tests:** `swift test` (must pass before opening a PR).

## Code & Design Rules

- **No network:** App Sandbox only, no network entitlements or networking code.
- **Design tokens:** Use `Theme.*` from [Sources/Tamarind/UI/Theme.swift](Sources/Tamarind/UI/Theme.swift) (documented in [DESIGN.md](DESIGN.md)), never raw colors or sizes.
- **Help copy:** Keep all FAQ and Settings tooltip text in [Sources/Tamarind/UI/Help.swift](Sources/Tamarind/UI/Help.swift).
- **Docs:** Update [README.md](README.md), [DESIGN.md](DESIGN.md), [CHANGELOG.md](CHANGELOG.md), and [docs/](docs/index.md) when behaviour changes.

## Release Channels

Changes merge into `main` first, then promote through `alpha → preview → beta → rc → stable`. See [docs/release-process.md](docs/release-process.md).
