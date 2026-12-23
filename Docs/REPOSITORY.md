# Repository layout and publication boundary

The local checkout is named `PocketHardhats/`. A default clone of `XtraLuck21/pocket-hardhats` may instead be named `pocket-hardhats/`. Both are valid. Use the directory containing `Package.swift` as the project root. All paths below are relative to that directory. Do not embed a personal home path in public documentation.

The root [English README](../README.md) is the landing page. Its language link opens the [Simplified Chinese README](../README.zh-CN.md), which links back. The language of the running app is independent of these links.

Both READMEs use `<picture>` with a dark-mode GIF and a light fallback. Keep the four Moon Mail animations, localized stills and Settings images together in [Previews](Previews/). See [rendering instructions](ART.md). The public 1.6.5 download link and the local 1.7.1 build are separate. Update release links only when matching release assets exist.

The repository uses Swift Package Manager. The Swift package, executable target and source directory use `PocketHardhats`. The test target is `PocketHardhatsTests`. The macOS app displays Pocket Hardhats and uses `local.pockethardhats.companion`. The file lists below describe what Git can include. A local remote configuration does not publish files.

| Path | Purpose |
| --- | --- |
| `README.md`, `README.zh-CN.md` | English and Simplified Chinese introductions |
| `Package.swift`, `.gitignore` | Swift package definition and exclusions |
| `Sources/PocketHardhats/App.swift` | AppKit entry point, menu bar, popover and in-process checks |
| `Sources/PocketHardhats/Core/` | Data provider, models and preferences |
| `Sources/PocketHardhats/UI/` | SwiftUI views, watcher, settings and offline rendering |
| `Sources/PocketHardhats/Art/` | Original pixel art and animation code |
| `Scripts/` | Build, verification, disk image and art tools, plist and localizations |
| `Tests/PocketHardhatsTests/` | XCTest cases, including generated SQLite fixtures |
| `Docs/INSTALL.md`, `Docs/INSTALL.zh-CN.md` | Bilingual installation and usage guides |
| Other public files in `Docs/` | Product, data, design, QA and experiment reports, offline design comparison and synthetic previews |

## Local only

- Git manages its own metadata and remote in `.git/`. The directory is never part of a commit.
- `.build*/`, `.swiftpm/`, Xcode user data, Python caches and derived output contain tool state, intermediate builds, test runs, packaging dependencies and backups.
- `dist/`, application bundles, DMGs, archives and debug symbols stay outside the source tree tracked by Git. Review selected release assets separately.
- The chronological agent log, personal working notes, original reference image, tool configuration, local logs, databases, JSONL records, environment files and signing keys are excluded. Public reports summarize the results.
- Use synthetic previews. Do not include real session screenshots, local activity databases or conversations. Ignore rules cannot detect private content inside an otherwise public file.

## Local checks

```sh
git remote -v
git status --short --ignored
git ls-files --cached --others --exclude-standard
git diff --cached --stat
```

The third command lists tracked and eligible untracked files. A file already tracked is unaffected by future ignore rules. Review the actual staged diff before publishing.

## Language

English is the development language for source identifiers, comments, engineering notes and tooling. The user-facing README and installation guide have parallel English and Simplified Chinese editions. Chinese strings remain in localization resources, UI text, language tests, Unicode fixtures and quoted interface or brand examples. Preserve original project and session names in the app.
