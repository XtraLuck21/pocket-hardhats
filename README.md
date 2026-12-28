# Pocket Hardhats

**English**　|　[简体中文](./README.zh-CN.md)　|　[Download and release notes · v1.9.0](https://github.com/XtraLuck21/pocket-hardhats/releases/tag/v1.9.0)

Who needs a reply? Which results are ready? Who’s still working? Click the hardhat in your Mac menu bar to check Codex sessions across projects.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./Docs/Previews/team-dark.gif">
  <img src="./Docs/Previews/team.gif" alt="Moon Mail is waiting for input, Luna has an unread result, and Bolt, Mochi and the route planner are running" width="330">
</picture>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./Docs/Previews/animals-dark.gif">
  <img src="./Docs/Previews/animals.gif" alt="The same sessions as animals with a yellow question sign, a green Ready flag and three workers using tools" width="330">
</picture>

*Pocket Hardhats 1.9.0 · Fictional Moon Mail sessions · Still images of [People](Docs/Previews/team.png) and [Animals](Docs/Previews/animals.png)*

Choose **Settings → Characters → Animals** to see an orange cat, puppy, rabbit, bear, penguin or hamster in a hardhat. **People** is the default. Switching styles keeps every session, trade, timer and reminder in place.

| Status | What to look for |
| --- | --- |
| **Needs Input** | A yellow sign flags a question. The time under the session name shows how long it has been waiting. Reply in Codex. |
| **Ready** | Luna raises a green flag with a check mark. Her result is unread and her turn timer has stopped. |
| **Running** | Bolt lays bricks, Mochi inspects and the route planner draws. The motion shows each worker’s trade. The label reports the detected activity. |

The menu bar shows one count at a time. The priority is **Needs Input → Ready → Running**. With a question and an unread result, the hardhat shows **1 waiting**. Answer in Codex and it switches to **1 ready** if the result is still unread.

## Meet your crew

- **Browse by Codex project.** Active and Recent group sessions under their Codex project name, even when a project spans several folders. Hover over the heading to see the folders in view. If the project is unclear, sessions stay grouped by folder.
- **Find a session.** Sessions keep their original Codex titles. Expand a parent to see its subagents and their roles. Running sessions stay in place as output streams in. New turns, questions and unread results can change the order.
- **Open in Codex.** Click a worker to open the main conversation. Use the area around the right chevron to fold the team. Only main conversations show **Needs Input** and **Ready**. Open a main row to dismiss its current Ready flag. A subagent shows **Running** or **Ended** and links back to the main conversation without dismissing its flag locally.
- **Right-click a worker.** Change the trade, animal or helmet color individually. In Animals mode, **Shuffle** changes all three together. The app saves animal and human appearances separately on your Mac.
- **Check elapsed time.** The right-hand timer includes waits. Choose **Recent** to see the final duration of each session’s last turn.
- **Set your preferences.** Choose English or Simplified Chinese and follow the system appearance or set a theme. Pause the animation or use macOS Reduce Motion.
- **Reopen from the Dock.** The Dock icon and menu bar hardhat stay available while the app runs. Click the Dock icon to see your crew or bring an open Settings window forward.

[Six trades](Docs/Previews/occupations.gif) · [Timers and ended turns](Docs/Previews/crew.gif) · [Dark animation](Docs/Previews/team-dark.gif) · [Settings](Docs/Previews/settings.png) · [Animal settings](Docs/Previews/settings-animals.png)

## Try it on your Mac

[**Download Pocket Hardhats 1.9.0 for Apple silicon (DMG)**](https://github.com/XtraLuck21/pocket-hardhats/releases/download/v1.9.0/PocketHardhats-1.9.0.dmg) · [Installation and first launch](Docs/INSTALL.md) · [Changelog](Docs/CHANGELOG.md)

Requires macOS 14 or later. Install the Codex desktop app to open conversations directly. Quit the previous version, open the disk image and drag the app into Applications or `~/Applications`. Launch it and click the hardhat in the menu bar. Open Settings to switch between English and Simplified Chinese.

This build uses an ad hoc signature. It has no Apple Developer ID signature or notarization. macOS may block first launch. See the installation guide before opening a downloaded copy.

### Build from source

Install Xcode and its command line tools, then run these commands in the folder containing `Package.swift`.

```sh
Scripts/build.sh --clean
open "dist/Pocket Hardhats.app"
```

## What the app can see

Pocket Hardhats reads compatible local Codex metadata. It does not install hooks, send session data over the network or store conversations. Local trade and appearance preferences are keyed by a hash of the session ID. The app remembers up to 512 acknowledged results as hashes of thread and turn IDs. Project names and session titles can be private. Close the popover before sharing your screen.

**Live coverage is partial.** Ready requires a compatible receipt. Older unread results can be missed. Local database formats may change. The app can miss short phases, plain text questions and approval requests. Unknown means there is insufficient evidence. Confirm requests and final outcomes in Codex. This is an independent project.

## Development

Run `Scripts/qa.sh` after building in a signed-in macOS desktop session. It uses synthetic data by default.

[Project report](Docs/PROJECT_REPORT.md) · [State and motion](Docs/STATUS_MOTION.md) · [Local data](Docs/INTEGRATION.md) · [QA](Docs/QA_V2.md) · [Collaboration](Docs/EXPERIMENT_REPORT.md) · [Repository layout](Docs/REPOSITORY.md)

## License

[MIT License](./LICENSE) · Copyright © 2026 XL (XtraLuck21)
