# Pocket Hardhats

**Project report · 1.9.0 · Native macOS menu bar app**

Pocket Hardhats puts a small construction crew in the Mac menu bar. Each project has a group, each session keeps its Codex title and each subagent can show a role. A click opens a 360-point popover with the current workers and their turn times.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Previews/team-dark.gif">
  <img src="Previews/team.gif" width="360" alt="A question, an unread result and three busy workers in the fictional Moon Mail project">
</picture>

## Project names

Active and Recent use the Codex project name when the local index confirms ownership. A project can span several working directories. Hover over a group to see the folders represented in the list. The [integration notes](INTEGRATION.md#project-identity-in-181) explain how the app resolves shared folders and missing identifiers.

## Open in Codex

In Active or Recent, click a worker to open the main conversation in Codex. Use the chevron area to fold a team and right-click for customization. Only main conversations show Needs Input and Ready. Subagents report Running or Ended, with Unknown reserved for missing evidence.

## Reading the crew

The [Moon Mail example](Previews/team.png) has one question, one unread result and three workers still running. The yellow sign takes priority in the menu bar. After you reply in Codex, the green check takes its place if the result is still unread. Once the unread count clears, the hardhat shows the number of running workers. A zero count is hidden.

| State | How to read it | Evidence and limits |
| --- | --- | --- |
| **Needs Input** | Answer the question in Codex. The subtitle measures the current wait. | A supported asynchronous question is outstanding. Plain text questions and approval requests may be missed. |
| **Ready** | Open the result in Codex. The timer has stopped. | A completed turn has a matching unread receipt. Opening the menu leaves it alone. An accepted main-row link dismisses that turn’s flag locally. A child link never records a local acknowledgement. |
| **Running** | The right-hand timer shows elapsed wall time, including any waits. | An open turn has fresh activity. Brief phases may finish before they can be observed. |
| **Ended** | Choose Recent for the last turn’s duration. | A valid completion or interruption ended the turn. Success is not guaranteed. |
| **Error / Unknown** | Check Codex for the outcome. | A failed main turn shows Error. A failed child turn shows Ended. Missing, stale or conflicting evidence produces Unknown. |

## A stable identity for each session

Luna, Bolt and Mochi are fictional names in the documentation. Live sessions retain their original titles. Workers keep a trade while active, including when a main conversation’s label briefly changes to Thinking, Writing, Researching or Building. A magnifier can belong to any worker assigned the inspector trade. It provides no evidence that a test command is running.

In 1.9.0, **Settings → Characters** switches the crew between People and [Animals](Previews/animals.gif). All six species can perform all six trades. Right-click to change a single choice. **Shuffle** changes the trade and either the animal and helmet color or the human worker’s palette. Reset restores the trade and current style’s appearance. Choices are local to the Mac and indexed by hashed session identifiers. The app offers English and Simplified Chinese, light and dark themes, Reduce Motion and a pause control.

## Local data and privacy

Integration remains **PARTIAL**. Swift, SwiftUI and AppKit provide the interface. A read-only provider checks compatible local Codex SQLite metadata, including the most recent 30 eligible threads, active sessions and related workers. Older unrelated unread results can be missed. A structured-question check returns a timestamp without retrieving the question text. Pocket Hardhats stores no conversation contents, installs no hooks and sends no session data over the network. Close the popover before sharing your screen if project or session names are sensitive.

A prior sample found all 12 reasoning and message items complete at first observation. The [integration notes](INTEGRATION.md) explain why Running can span several phases. The [status guide](STATUS_MOTION.md) documents the evidence for each display.

## Tests and collaboration

Design, engineering and QA agents worked in parallel with a lead integrating their work. The project moved from a pose for each tool toward stable trades after local observations showed that many live turns only exposed Running. The interactive demo was retired in 1.6.4. The README uses the same SwiftUI rows with isolated sample data.

[Version 1.9.0 build 25](QA_V2.md#release-verification-for-190) passed 117 tests. New coverage includes animal and helmet selection, saved preferences, switching styles and steady facial expressions. The release checks include a separate desktop retest after a Settings shortcut failure.

Version 1.8.2 build 22 passed 110 tests and 226 packaged checks. The suite retired checks for the removed Dock switch and added focus and window lifecycle checks.

Version 1.8.1 build 21 passed 118 tests and 292 packaged checks. A local read verified the project label on two sessions. Synthetic tests covered multiple roots, shared directories and distinct projects with the same name.

Version 1.8.0 build 20 passed 114 tests and 292 packaged checks. In a live check, the main row and a subagent both returned to the correct main conversation. The pending question cleared after a reply. Automated tests covered unread reminders with synthetic receipts. A regression test replayed 24 alternating updates across six sessions in three fictional projects. The list kept its order as new output arrived. A new top-level turn moved its session and project to the front. See the [QA report](QA_V2.md) and [collaboration record](EXPERIMENT_REPORT.md).

## Dock behavior

Pocket Hardhats keeps its Dock icon and menu bar hardhat while running. Closing Settings leaves monitoring active. Earlier releases sometimes lost keyboard focus during a Dock change or when reopening Settings. Version 1.8.2 removes the switch and the timed focus recovery code. A [100-cycle reopen test](QA_V2.md#settings-window-in-182) on one Mac observed no unexpected focus loss.

## Install Pocket Hardhats

The disk image requires Apple silicon and macOS 14 or later. It contains an ad hoc signed app without Developer ID signing or notarization. Download the [1.9.0 release](https://github.com/XtraLuck21/pocket-hardhats/releases/tag/v1.9.0) or build from source on a Mac with Xcode and its command line tools.

```sh
Scripts/build.sh --clean
open "dist/Pocket Hardhats.app"
```

See [installation and usage](INSTALL.md) for upgrading an existing copy and reopening it from Finder. Pocket Hardhats is an independent project.
