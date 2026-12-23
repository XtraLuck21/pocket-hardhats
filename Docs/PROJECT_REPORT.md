# Pocket Hardhats

**Project report · v1.6.5 · macOS preview**

Swift · SwiftUI · AppKit · SQLite

When several Codex sessions are active, a glance at the menu bar can tell you which one needs a reply. Each session keeps a familiar worker. The pose changes with the evidence available on this Mac.

![A simulated project with a parent session and three subagents](Previews/team.gif)

*Animated example. The project, workers and activity shown here are fictional.*

## A glance between tasks

A developer starts a task in one project, switches to another and keeps working. A number beside the hardhat shows how many workers are active. When a supported question arrives, the number changes to a waiting count. One click reveals the project and session to revisit in Codex.

The popover is about 360 points wide. It preserves session titles, nests subagents under their parent and displays a role when one is available. It prioritizes requests for input and keeps completed sessions in Recent. There are no productivity scores.

## How much can a worker tell you?

A worker keeps the same outfit across visits. Its action follows the latest supported evidence. A worker carrying bricks represents a file change. A worker with a shovel represents a web search. A worker jogging in place means the turn is active but the specific phase is unclear.

| Signal | What the app can say | Limit |
| --- | --- | --- |
| Latest turn and timestamps | Running, Ended or Error | Ended includes an interrupted turn. It does not certify success. |
| Outstanding structured question | Needs input | Plain text questions and approval requests are outside coverage. |
| Open web search or file change | Researching or Building | File changes may include documentation. Short events can be missed. |
| Open reasoning or agent message | Thinking or Writing | Only within a 15-second window. Completed items can produce a brief retrospective hint. |
| Missing, stale or conflicting data | Unknown | The app avoids inferring activity from a title or an agent's role. |

The artwork includes a magnifying glass for testing, reserved for offline previews. A command execution alone is insufficient to classify a live session as testing. See the [state-to-animation map](STATUS_MOTION.md).

## Local data and privacy

Live integration is **PARTIAL**. The app uses read-only queries against the local Codex session index and history. These are internal data structures that can change across versions. A local SQLite expression checks the shape of an asynchronous question and returns a timestamp. The app does not retrieve the question text or save conversation contents. Session and project names can still be sensitive. Close the popover before sharing your screen. The README animation uses fixed fictional records.

The app does not install hooks or register itself to start at login. It supports English and Simplified Chinese, system or fixed appearance, reduced motion and optional Dock visibility.

## Building and testing with agents

A lead coordinated three Codex subagents responsible for design, engineering and independent QA. The designer compared animation variants using the same four workers. The user chose an explicit mapping from activity to action. The team kept the original art and removed the competing idea of assigning decorative actions by identity.

A user found that turning off Show in Dock made Settings disappear. The old test had brought the window back to the front before each click. With that helper removed, the old implementation reported a visible window while both the window and application had lost focus. Version 1.6.1 restored focus after the transition, but a user noticed a flash. New probes captured the brief focus loss on the previous build. Version 1.6.2 deferred removal until Settings closed. This kept focus steady, but the icon no longer followed the switch immediately.

On 1.6.2, QA passed 71 unit tests, 44 smoke assertions and 168 interaction assertions. Across eight switch-off observations in English and Simplified Chinese, 1,025 samples showed no window state gaps and no focus loss notifications were received. These checks use synthetic session records and AppKit state, without screen recording. A separate live check on one project confirmed the installed build could distinguish running and ended workers at the time of sampling. It did not establish reliable live detection of every phase.

Version 1.6.3 changes the Dock policy as soon as the switch is clicked. Settings briefly stays above other windows during the transition and returns to its normal level. macOS can still report a brief change of keyboard focus. The regression test checks window visibility, focus duration, policy, and a follow-up click independently. Across eight removals, QA found no visibility gaps in 977 samples. The longest measured interruption to keyboard focus was 36 ms. The window accepted the next click in every run.

[QA results](QA.md) · [Collaboration report](EXPERIMENT_REPORT.md) · [Data source and evidence](INTEGRATION.md)

Version 1.6.4 removes the interactive demo from both development and release builds. The app starts with read-only local monitoring. If data is unavailable it shows a retry action. Offline exports and isolated tests use immutable samples that cannot start a local watcher.

Version 1.6.5 unifies the package and app identity and simplifies the footer. In a two-minute sample of one turn, all 12 reasoning and message items were complete when first observed. Running can therefore span multiple phases. The [observation notes](INTEGRATION.md) explain the scope and limits of this finding.

## Try the preview

The build targets macOS 14 and later. The tested package is for Apple silicon and is locally signed, without Developer ID signing or notarization. Build from source on a Mac with Xcode and the Swift toolchain.

```sh
Scripts/build.sh --clean
open "dist/Pocket Hardhats.app"
```

Open the app to check local compatibility. See [installation and usage](INSTALL.md). The next validation priority is measuring which short-lived phases survive local sampling across Codex versions. Pocket Hardhats is an independent project.
