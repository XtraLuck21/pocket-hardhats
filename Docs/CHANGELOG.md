# Pocket Hardhats changelog

Versions appear newest first. Dates use the project's Pacific calendar day. **Public** links to a published GitHub release. **Local** identifies a version developed or tested without a separate public release. Build numbers appear where the project records confirm them.

[Public releases](https://github.com/XtraLuck21/pocket-hardhats/releases) · [Current behavior](PRODUCT.md) · [Status and motion](STATUS_MOTION.md) · [How to update this log](REPOSITORY.md#version-updates)

## 1.9.0 — Animal characters

2026-12-28 · **[Public](https://github.com/XtraLuck21/pocket-hardhats/releases/tag/v1.9.0)** · Build 25

Choose **Settings → Characters → Animals** for six hardhat animals. Right-click any worker to change its animal or helmet color. The release includes the steady expressions from build 24 and open eyes at rest from build 25.

[Download the DMG](https://github.com/XtraLuck21/pocket-hardhats/releases/download/v1.9.0/PocketHardhats-1.9.0.dmg) · [Animal preview](Previews/animals.gif) · [Release checks](QA_V2.md#release-verification-for-190) · [Changes since 1.8.2](https://github.com/XtraLuck21/pocket-hardhats/compare/v1.8.2...v1.9.0)

### Build 25 — Eyes open at rest

- **Changed** — All six animals now keep their eyes open during coffee breaks. Their resting pose and cup stay the same.

### Build 24 — Steady facial expressions

2026-12-28 · **Local** · Build 24

- **Changed** — All six animals keep the same eyes and mouth throughout each action. Timed blinks and the rabbit’s extra blink on hops are removed. Resting and error expressions, hats, tools and movement timing are unchanged.

### Build 23 — Animal characters

2026-12-28 · **Local** · Build 23

- **Added** — Settings → Characters switches between People (the default) and Animals. Each of the six animals wears a hardhat and performs all six trades without a uniform.
- **Customization** — Right-click a worker to change the animal or helmet, shuffle the current look and trade, or reset. Animal choices and human outfits are stored independently. Both use the same session, trade, reminders and timers.
- **Motion** — Animal poses use the existing 28 × 28 grid and animation clock. Pause and Reduce Motion keep the input sign and Ready flag visible.

## 1.8.2 — Always show the Dock icon

2026-12-27 · **[Public](https://github.com/XtraLuck21/pocket-hardhats/releases/tag/v1.8.2)** · Build 22

- **Changed** — Pocket Hardhats runs as a regular Mac app with both a Dock icon and the menu bar hardhat. Closing Settings leaves monitoring active. Previous Dock visibility preferences are ignored.
- **Removed** — The Show in Dock switch, runtime activation policy changes and timed focus recovery. Settings now uses a single panel that can receive keyboard input even when the system leaves another app in the foreground.

[Window and release checks](QA_V2.md#settings-window-in-182) · [Changes since 1.8.1](https://github.com/XtraLuck21/pocket-hardhats/compare/v1.8.1...v1.8.2)

## 1.8.1 — Codex project names

2026-12-27 · **[Public](https://github.com/XtraLuck21/pocket-hardhats/releases/tag/v1.8.1)** · Build 21

- **Changed** — Active and Recent use the project name from Codex. Sessions in different registered folders of one project share a section. Renaming the project preserves its collapsed state.
- **Fixed** — A subagent in another folder of the same project can open its main conversation. Separate projects with identical names remain distinct.
- **Added** — Hover over a project to see the folders represented in the list, or over a session to see its working directory. [Missing or ambiguous project metadata](INTEGRATION.md#project-identity-in-181) falls back to folder grouping.

[Release checks](QA_V2.md#release-verification-for-181) · [Changes since 1.8.0](https://github.com/XtraLuck21/pocket-hardhats/compare/v1.8.0...v1.8.1)

## 1.8.0 — Open in Codex

2026-12-25 · **[Public](https://github.com/XtraLuck21/pocket-hardhats/releases/tag/v1.8.0)** · Build 20

### Build 20 — Main conversations own reminders

- **Changed** — Only main conversations can show Needs Input or Ready, start a wait timer, or move a project into an attention group. Subagents still contribute to the running count.
- **Changed** — Subagents keep their name, role, trade and turn duration. Active work shows Running. Completed, interrupted and failed turns show Ended. Insufficient evidence still shows Unknown.
- **Changed** — Clicking a child opens its main conversation without recording a local acknowledgement. Clicking the main row dismisses only the Ready result that was present when clicked. Changes to Codex's own read receipts still apply.
- **Removed** — Subagent question extraction, receipt checks and local acknowledgements. The bilingual animation now shows the unread result on a separate main conversation.

[Release checks and known focus issue](QA_V2.md#release-verification-for-180) · `973ade0`

### Build 19 — Conversation shortcuts (local preview)

- **Added** — Click a worker in Active or Recent to open the corresponding main conversation in Codex. The row highlights on hover. A separate 44 × 64 pt target on the right folds the subagents. Right-click still customizes the worker.
- **Added** — Local, per-turn Ready acknowledgements after macOS accepts a navigation request. Failed requests, outstanding questions and newly arriving results retain their reminders. This build acknowledged a family on a main click and one worker on a child click. Build 20 narrowed that behavior.
- **Fixed** — Reopening the app while Settings is visible brings Settings forward without giving the popover keyboard focus.

[Build 19 checks](QA_V2.md#local-build-19-regression) · `fb663de`

## 1.7.2 — Stable project order

2026-12-23 · **[Public](https://github.com/XtraLuck21/pocket-hardhats/releases/tag/v1.7.2)** · Build 18

- **Fixed** — Concurrent projects and main sessions no longer swap positions whenever output arrives. Running work sorts by main-turn start time, with stable ties. New questions, unread results and new main turns can still change priority.
- **Changed** — Sibling order stays stable within each priority level, including while nested agents start work.

## 1.7.1 — Shuffle the whole worker

2026-12-23 · **[Public](https://github.com/XtraLuck21/pocket-hardhats/releases/tag/v1.7.1)** · Build 17

- **Changed** — Shuffle changes the trade, helmet, skin tone and uniform together. Automatic assignment and reset remain available.
- **Fixed** — Improved Settings visibility and focus during Dock changes.
- **Changed** — Updated both README animations to show Needs Input, Ready and Running together. A pending question keeps priority in the menu bar.

## 1.7.0 — Trades, timers and unread results

2026-12-23 · **Local** · Build 16

- **Added** — Six automatically assigned trades with distinct work loops and gestures. Right-click to change a trade or helmet, shuffle appearance or reset a worker. Assignments persist across launches.
- **Added** — Elapsed time for the current turn, final duration for the previous turn and a separate time waiting for a reply. Total time includes the wait.
- **Added** — A green Ready flag for a completed turn with a matching unread receipt. The provider briefly rechecks delayed receipts. The menu prioritizes Needs Input, then Ready, then Running.
- **Changed** — A worker's trade controls the work animation. The activity label continues to reflect available evidence.

## 1.6.5 — First public release

2026-12-23 · **[Public](https://github.com/XtraLuck21/pocket-hardhats/releases/tag/v1.6.5)** · Build 15

- **Added** — The first public Apple silicon disk image and bilingual installation notes.
- **Changed** — Aligned the Swift package, executable, test target, app identifier and preference keys with Pocket Hardhats. Removed the redundant read-only footer label while keeping read-only access.
- **Fixed** — Improved keyboard focus recovery when showing or hiding the Dock icon. Local candidate builds 13 and 14 exposed focus regressions during testing. Build 15 shipped.

## 1.6.4 — Local activity only

2026-12-23 · **Local** · Build 12

- **Removed** — The interactive demo, source picker and manual scenario controls from development and packaged apps. Both now open directly on local activity.
- **Added** — Animated README previews rendered offline from fictional sessions in both languages. The retired demo command exits before loading local sessions.

## 1.6.3 — Immediate Dock changes

2026-12-23 · **Local** · Build 11

- **Fixed** — Show in Dock takes effect with Settings still open. The menu bar item remains accessible.
- **Changed** — Updated project paths after the folder rename and linked the English and Simplified Chinese READMEs in both directions.

## 1.6.2 — Temporary Dock workaround

2026-12-23 · **Local** · Build 10

- **Changed** — Saved the Dock preference immediately but delayed hiding the icon until Settings closed to avoid a visible flash. Turning the option back on cancelled the pending change. Version 1.6.3 replaced this workaround.

## 1.6.1 — Manual launch

2026-12-23 · **Local** · Build 9

- **Removed** — Launch at Login and its registration controls. The app starts manually and leaves separately configured system login items alone.
- **Fixed** — Kept Settings usable after switching off Show in Dock. Later builds refined focus handling.

## 1.6.0 — Appearance and Finder

2026-12-23 · **Local** · Build 8

- **Added** — System, Light and Dark appearance options.
- **Added** — Show in Finder reveals the running app, including a copy installed in the user's personal Applications folder.

## 1.5.0 — Separate Settings window

2026-12-23 · **Local** · Build 7

- **Added** — A reusable Settings window for language, Show in Dock and Launch at Login. Both switches defaulted to off. Closing Settings left the menu bar app running. Version 1.6.1 removed Launch at Login.

## 1.4.0 — Pocket Hardhats

2026-12-23 · **Local** · Build 6

- **Changed** — Adopted Pocket Hardhats and its Simplified Chinese name, 口袋工地. Kept the existing icon, workers and project grouping.
- **Added** — Role labels for recognized subagents. Main conversations retain the titles supplied by Codex.

## 1.3.0 — English and Simplified Chinese

2026-12-22 · **Local**

- **Added** — English by default and a persistent Simplified Chinese option. Switching languages updates the interface immediately and preserves project and session names.
- **Fixed** — Enlarged footer hit areas to include the gaps between icons and labels.

## 1.2.0 — Installation and questions

2026-12-22 · **Local**

- **Added** — Drag-and-drop installation from a disk image. Launching or reopening the app brings up the crew. Dismissing the popover leaves monitoring active.
- **Added** — Structured Codex questions raise a menu bar count and move the relevant conversation to the top. Replies stay in Codex and clear the reminder when detected.

## 1.1.1 — Cross-project detection

2026-12-22 · **Local**

- **Fixed** — A running session could appear ended when its latest turn used a separate history identifier. The provider now resolves that mapping across projects.

## 1.1.0 — Active conversations and teams

2026-12-22 · **Local**

- **Added** — Active and Recent views, expandable main conversations with subagents, file-change refreshes and evidence-based Running, Thinking and Writing labels.
- **Fixed** — Read fully checkpointed local databases even when their auxiliary files are absent. Frequent activity updates no longer keep resetting the animation timer.

## 1.0.0 — First local prototype

2026-12-22 · **Local**

- **Added** — A native macOS menu bar companion with a hardhat icon, compact popover, collapsible projects and a stable animated pixel worker per session.
- **Added** — Read-only local activity monitoring with an Unknown fallback, a separate interactive demo, pause controls, light and dark appearances and Reduce Motion support.

---

The early history comes from the [original QA report](QA.md), [product notes](PRODUCT.md) and [collaboration report](EXPERIMENT_REPORT.md). Git history begins at 1.6.5. See the [later QA report](QA_V2.md) for build-level checks from 1.7.0 onward.
