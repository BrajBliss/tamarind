# Release Process & GitHub Setup

## Branch Promotion Pipeline

All feature work merges into `main` first. Releases promote sequentially through channels:

```mermaid
flowchart LR
    F["feature/*"] -->|"PR + CI + Approval"| M["main (Checkpoint)"]
    M -->|"PR + CI + Approval"| A["alpha"]
    A -->|"PR + CI + Approval"| P["preview"]
    P -->|"PR + CI + Approval"| B["beta"]
    B -->|"PR + CI + Approval"| R["rc (Release Candidate)"]
    R -->|"PR + CI + Approval"| S["stable (Production)"]
```

| Branch | Channel | GitHub Release Tag | Prerelease |
|---|---|---|---|
| `main` | Integration checkpoint | — | — |
| `alpha` | Internal / earliest builds | `v<VERSION>-alpha.<RUN>` | Yes |
| `preview` | Early preview | `v<VERSION>-preview.<RUN>` | Yes |
| `beta` | Feature-complete testing | `v<VERSION>-beta.<RUN>` | Yes |
| `rc` | Release candidate | `v<VERSION>-rc.<RUN>` | Yes |
| `stable` | Public production release | `v<VERSION>` | No |

## Automated Workflows

1. **CI (`.github/workflows/ci.yml`)**: Runs `swift test` and `swift build -c release --arch arm64` on every PR targeting `main`, `alpha`, `preview`, `beta`, `rc`, or `stable`.
2. **Release (`.github/workflows/release.yml`)**: Runs on push/merge to `alpha`, `preview`, `beta`, `rc`, or `stable`. Reads `VERSION`, builds `Tamarind.app`, Developer ID signs & notarizes when Apple secrets are configured, packages `Tamarind-<tag>-arm64.dmg` + `.zip`, extracts notes from `CHANGELOG.md`, and publishes a GitHub Release.

### Optional Signing & Notarization Secrets
Add these under **Settings → Secrets and variables → Actions** when ready to distribute signed builds outside your Mac:
- `APPLE_CERTIFICATE_BASE64`, `APPLE_CERTIFICATE_PASSWORD`, `APPLE_SIGNING_IDENTITY`
- `APPLE_API_KEY_ID`, `APPLE_API_ISSUER_ID`, `APPLE_API_PRIVATE_KEY` (for `xcrun notarytool` + `stapler`)
3. **Landing Page (`.github/workflows/pages.yml`)**: Deploys `site/` to GitHub Pages whenever `site/**` updates on `main` or `stable`.

> **Note on macOS 27 SDK:** `Package.swift` targets `macOS 27.0`. If GitHub-hosted `macos-latest` runners do not yet include the macOS 27 SDK, register your Apple silicon Mac as a self-hosted runner and set `runs-on: [self-hosted, macOS, ARM64]` in `ci.yml` and `release.yml`.

## Versioning & Changelog

1. Bump `VERSION` (e.g. `1.0.1`).
2. Move items from `## [Unreleased]` to `## [1.0.1] - YYYY-MM-DD` in `CHANGELOG.md`.
3. Update the changelog entry in `site/index.html` if desired.
4. Merge PR into `main`, then promote `main → alpha → preview → beta → rc → stable`.

## GitHub Settings Checklist

### 1. Branch Rulesets (Block unapproved or failing merges)
Go to **Settings → Rules → Rulesets → New branch ruleset**:
- **Ruleset name:** `Protect release & main branches`
- **Enforcement status:** `Active`
- **Target branches:** Add `main`, `alpha`, `preview`, `beta`, `rc`, `stable`
- **Branch protections:**
  - Enable **Require a pull request before merging** → **Required approvals:** `1` (and **Dismiss stale pull request approvals when new commits are pushed**)
  - Enable **Require status checks to pass** → Add status check `Build & Unit Tests`
  - Enable **Block force pushes**
  - Enable **Restrict deletions**

### 2. GitHub Pages (Host `site/`)
Go to **Settings → Pages**:
- Under **Build and deployment → Source**, select **GitHub Actions** (not `Deploy from a branch`).
- Trigger **Deploy Landing Page** from the **Actions** tab (or push a change under `site/`).
- *Note:* While the repository is **Private**, GitHub Pages requires a paid GitHub plan; switching the repository to **Public** makes Pages free.
