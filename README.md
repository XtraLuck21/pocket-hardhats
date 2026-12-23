# Pocket Hardhats

**English**　|　[简体中文](./README.zh-CN.md)

Who needs a reply? Which results are ready? Who’s still working? Click the hardhat in your Mac menu bar to check Codex sessions across projects.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./Docs/Previews/team-dark.gif">
  <img src="./Docs/Previews/team.gif" alt="Moon Mail is waiting for input, Luna has an unread result, and Bolt, Mochi and the route planner are running" width="360">
</picture>

*Pocket Hardhats 1.7.1 with a fictional Moon Mail crew · [Still image](Docs/Previews/team.png)*

| Status | What to look for |
| --- | --- |
| **Needs Input** | A yellow sign flags a question. The time under the session name shows how long it has been waiting. Reply in Codex. |
| **Ready** | Luna raises a green flag with a check mark. Her result is unread and her turn timer has stopped. |
| **Running** | Bolt lays bricks, Mochi inspects and the route planner draws. The motion shows each worker’s trade. The label reports the detected activity. |

The menu bar shows one count at a time. The priority is **Needs Input → Ready → Running**. With a question and an unread result, the hardhat shows **1 waiting**. Answer in Codex and it switches to **1 ready** if the result is still unread.

## Meet your crew

- **Browse by project.** Sessions keep their original Codex titles. Expand a parent to see its subagents and their roles.
- **Right-click a worker.** Each session keeps an automatically assigned trade. Pick a different trade or helmet, choose **Shuffle** for a new trade and palette, or reset the worker.
- **Check elapsed time.** The right-hand timer includes waits. Choose **Recent** to see the final duration of each session’s last turn.
- **Set your preferences.** Choose English or Simplified Chinese, follow the system appearance or set a theme, and show or hide the Dock icon. You can pause the animation or use macOS Reduce Motion.

[Six trades](Docs/Previews/occupations.gif) · [Timers and ended turns](Docs/Previews/crew.gif) · [Dark animation](Docs/Previews/team-dark.gif) · [Settings](Docs/Previews/settings.png)

## Try it on your Mac

**Build 1.7.1 from source** for the trades, timers and unread flags shown above. Requires macOS 14 or later, Xcode and its command line tools. Tested on Apple silicon. Run these commands in the folder containing `Package.swift`.

```sh
Scripts/build.sh --clean
open "dist/Pocket Hardhats.app"
```

The app starts in English. Open Settings from the gear to change the language. For a personal installation, copy the app to `~/Applications` and reopen it from Finder.

[Download the earlier 1.6.5 preview for Apple silicon (DMG)](https://github.com/XtraLuck21/pocket-hardhats/releases/download/v1.6.5/PocketHardhats-1.6.5.dmg) · [Installation and first launch](Docs/INSTALL.md)

The 1.6.5 download predates trades, timers and unread flags. Preview builds use an ad hoc signature and have no Apple notarization. macOS may block a downloaded copy on first open.

## What the app can see

Pocket Hardhats reads compatible local Codex metadata. It does not install hooks, send session data over the network or store conversations. Local trade and appearance preferences are keyed by a hash of the session ID. Project names and session titles can be private. Close the popover before sharing your screen.

**Live coverage is partial.** Ready requires a compatible receipt. Older unread results can be missed. Local database formats may change. The app can miss short phases, plain text questions and approval requests. Unknown means there is insufficient evidence. Confirm requests and final outcomes in Codex. This is an independent project.

## Development

Run `Scripts/qa.sh` after building in a signed-in macOS desktop session. It uses synthetic data by default.

[Project report](Docs/PROJECT_REPORT.md) · [State and motion](Docs/STATUS_MOTION.md) · [Local data](Docs/INTEGRATION.md) · [QA](Docs/QA_V2.md) · [Collaboration](Docs/EXPERIMENT_REPORT.md) · [Repository layout](Docs/REPOSITORY.md)
