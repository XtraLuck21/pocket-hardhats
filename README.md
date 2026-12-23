# Pocket Hardhats

**English**　|　[简体中文](./README.zh-CN.md)

Which Codex sessions are still working, and which ones need a reply? Click the hardhat in your Mac menu bar to see your crew across projects.

<img src="./Docs/Previews/team.gif" alt="Animated example of a Codex session and three subagents" width="360">

*This animation uses fictional sessions. The app only shows local Codex activity.*

## Take a look

- Each project has a crew. Each session keeps its own pixel worker and its original Codex title. Expand a parent session to see its subagents.
- A worker's action follows its current state. A sign means there is a supported question to answer in Codex. A seated worker has finished the latest turn.
- Choose English or Simplified Chinese, follow the system appearance or set a theme, and show or hide the Dock icon without closing Settings. Pause the animation or use macOS Reduce Motion.

[More worker animations](Docs/Previews/crew.gif) · [Dark mode](Docs/Previews/dark.png) · [Settings](Docs/Previews/settings.png)

## Try it on your Mac

[Download Pocket Hardhats 1.6.5 for Apple silicon (DMG)](https://github.com/XtraLuck21/pocket-hardhats/releases/download/v1.6.5/PocketHardhats-1.6.5.dmg) · [Installation and first launch](Docs/INSTALL.md)

**Preview 1.6.5** targets macOS 14 or newer. Tested on Apple silicon. With Xcode and its command line tools installed, open Terminal in the folder containing `Package.swift` and run the following commands.

```sh
Scripts/build.sh --clean
open "dist/Pocket Hardhats.app"
```

Click the hardhat in your menu bar to see local sessions. Choose **Recent** to include finished work or **Active** to return to ongoing sessions.

The prebuilt preview uses an ad hoc signature and has no Apple notarization. macOS may block a downloaded copy on first open. Read the [installation and safety guide](Docs/INSTALL.md) before using a download.

## What the app can see

Pocket Hardhats reads compatible local Codex metadata. It does not install hooks, send session data over the network or store conversations. Project names and session titles can be private. Close the popover before sharing your screen.

**Live coverage is partial.** Local database formats may change. The app can miss short phases, plain text questions and approval requests. Unknown means there is insufficient evidence. Confirm requests and final outcomes in Codex. This is an independent project.

## Development

Run `Scripts/qa.sh` after building in a signed-in macOS desktop session. It uses synthetic data by default.

[Project report](Docs/PROJECT_REPORT.md) · [State and motion](Docs/STATUS_MOTION.md) · [Local data](Docs/INTEGRATION.md) · [QA](Docs/QA.md) · [Collaboration](Docs/EXPERIMENT_REPORT.md) · [Repository layout](Docs/REPOSITORY.md)
