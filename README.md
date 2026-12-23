# Pocket Hardhats

**English**　|　[简体中文](./README.zh-CN.md)

Which Codex sessions are still working, and which ones need a reply? Click the hardhat in your Mac menu bar to see your crew across projects.

<img src="./Docs/Previews/team.gif" alt="Animated example of a Codex session and three subagents" width="360">

*Rendered from the 1.7.0 source build with fictional sessions. The 1.7.1 source build adds full-worker Shuffle. The 1.6.5 download below predates trades, timers and unread flags.*

## Take a look

- Each project has a crew. Each session keeps its own pixel worker and its original Codex title. Expand a parent session to see its subagents.
- **Right-click a row** to pick a trade, choose a helmet color, choose **Shuffle** to change both the trade and all colors, or reset the worker. Each session keeps one of six automatic trades. The animation illustrates the trade. The label shows the activity Codex reported.
- A yellow sign means a reply is needed. A green flag with a check mark marks an unread result. The menu prioritizes questions. Once you answer the last question in Codex, any remaining unread results take its place.
- The clock on the right measures the full turn, including waits. The separate wait counter starts when a question arrives. Choose **Recent** to see final durations for ended turns.
- Choose English or Simplified Chinese, follow the system appearance or set a theme, and show or hide the Dock icon without closing Settings. Pause the animation or use macOS Reduce Motion.

[Six trades](Docs/Previews/occupations.gif) · [Timers and ended turns](Docs/Previews/crew.gif) · [Dark mode](Docs/Previews/team-dark.gif) · [Settings](Docs/Previews/settings.png)

## Try it on your Mac

[Download Pocket Hardhats 1.6.5 for Apple silicon (DMG)](https://github.com/XtraLuck21/pocket-hardhats/releases/download/v1.6.5/PocketHardhats-1.6.5.dmg) · [Installation and first launch](Docs/INSTALL.md)

**Preview 1.6.5** targets macOS 14 or newer. Tested on Apple silicon. With Xcode and its command line tools installed, open Terminal in the folder containing `Package.swift` and run the following commands.

```sh
Scripts/build.sh --clean
open "dist/Pocket Hardhats.app"
```

Click the hardhat in your menu bar to see local sessions. Choose **Recent** to include finished work or **Active** to return to ongoing and unread sessions.

The prebuilt preview uses an ad hoc signature and has no Apple notarization. macOS may block a downloaded copy on first open. Read the [installation and safety guide](Docs/INSTALL.md) before using a download.

## What the app can see

Pocket Hardhats reads compatible local Codex metadata. It does not install hooks, send session data over the network or store conversations. Local trade and appearance preferences are keyed by a hash of the session ID. Project names and session titles can be private. Close the popover before sharing your screen.

**Live coverage is partial.** Ready requires a compatible receipt. Older unread results can be missed. Local database formats may change. The app can miss short phases, plain text questions and approval requests. Unknown means there is insufficient evidence. Confirm requests and final outcomes in Codex. This is an independent project.

## Development

Run `Scripts/qa.sh` after building in a signed-in macOS desktop session. It uses synthetic data by default.

[Project report](Docs/PROJECT_REPORT.md) · [State and motion](Docs/STATUS_MOTION.md) · [Local data](Docs/INTEGRATION.md) · [QA](Docs/QA_V2.md) · [Collaboration](Docs/EXPERIMENT_REPORT.md) · [Repository layout](Docs/REPOSITORY.md)
