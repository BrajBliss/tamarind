# Tamarind Documentation Index

Primary navigation hub for [BrajBliss/tamarind](https://github.com/BrajBliss/tamarind).

## Guides & Architecture

| Topic | Link | What's inside |
|---|---|---|
| **Architecture & Data Flow** | [architecture.md](architecture.md) | Module map, sandbox/privacy boundaries, clipboard & emoji Mermaid sequence diagrams |
| **Release Process & GitHub Setup** | [release-process.md](release-process.md) | `main → alpha → preview → beta → rc → stable` flow, Rulesets, and GitHub Pages guide |
| **Design System** | [../DESIGN.md](../DESIGN.md) | Visual tokens (`Theme.swift`), Liquid Glass rules, icon generation, and copy guidelines |
| **Project Overview** | [../README.md](../README.md) | Build & run steps, keyboard shortcuts, privacy, data location, and license/brand note |
| **Contributing** | [../CONTRIBUTING.md](../CONTRIBUTING.md) | Collaborator PR access, local tests, code rules, and release channels |
| **Changelog** | [../CHANGELOG.md](../CHANGELOG.md) | Version history and release notes |

## Automation & Source

| Area | Link | Purpose |
|---|---|---|
| **CI Workflow** | [ci.yml](../.github/workflows/ci.yml) | Runs `swift test` and release build check on PRs |
| **Release Workflow** | [release.yml](../.github/workflows/release.yml) | Builds `Tamarind.app`, zips it, and publishes GitHub Releases |
| **Pages Workflow** | [pages.yml](../.github/workflows/pages.yml) | Deploys `site/` to GitHub Pages |
| **Unit Tests** | [TamarindTests.swift](../Tests/TamarindTests/TamarindTests.swift) | Swift Testing suite (`swift test`) |
| **Landing Page** | [site/index.html](../site/index.html) | Standalone site with Changelog and Releases download links |
