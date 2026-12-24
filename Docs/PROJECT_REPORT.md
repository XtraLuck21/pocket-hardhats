# Pocket Hardhats

**Project report · 1.7.2 · Native macOS preview**

Pocket Hardhats puts a small construction crew in the Mac menu bar. Each project has a group, each session keeps its Codex title and each subagent can show a role. A click opens a 360-point popover with the current workers and their turn times.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Previews/team-dark.gif">
  <img src="Previews/team.gif" width="360" alt="A question, an unread result and three busy workers in the fictional Moon Mail project">
</picture>

## Reading the crew

The [Moon Mail example](Previews/team.png) has one question, one unread result and three workers still running. The yellow sign takes priority in the menu bar. After you reply in Codex, the green check takes its place if the result is still unread. Once the unread count clears, the hardhat shows the number of running workers. A zero count is hidden.

| State | How to read it | Evidence and limits |
| --- | --- | --- |
| **Needs Input** | Answer the question in Codex. The subtitle measures the current wait. | A supported asynchronous question is outstanding. Plain text questions and approval requests may be missed. |
| **Ready** | Open the result in Codex. The timer has stopped. | A completed turn has a matching unread receipt. The popover never marks a result read. |
| **Running** | The right-hand timer shows elapsed wall time, including any waits. | An open turn has fresh activity. Brief phases may finish before they can be observed. |
| **Ended** | Choose Recent for the last turn’s duration. | A valid completion or interruption ended the turn. Success is not guaranteed. |
| **Error / Unknown** | Check Codex for the outcome. | Failure is explicit. Missing, stale or conflicting evidence produces Unknown. |

## A stable identity for each session

Luna, Bolt and Mochi are fictional names in the documentation. Live sessions retain their original titles. Workers keep a trade while active, including when the label briefly changes to Thinking, Writing, Researching or Building. A magnifier can belong to any worker assigned the inspector trade. It provides no evidence that a test command is running.

A right-click lets you choose a trade, change a helmet or use **Shuffle** to change the trade, helmet, skin tone and overalls in one step. Reset restores the original worker. Choices are local to the Mac and indexed by hashed session identifiers. The app offers English and Simplified Chinese, light and dark themes, Reduce Motion, a pause control and optional Dock visibility.

## Local data and privacy

Integration remains **PARTIAL**. Swift, SwiftUI and AppKit provide the interface. A read-only provider checks compatible local Codex SQLite metadata, including the most recent 30 eligible threads, active sessions and related workers. Older unrelated unread results can be missed. A structured-question check returns a timestamp without retrieving the question text. Pocket Hardhats stores no conversation contents, installs no hooks and sends no session data over the network. Close the popover before sharing your screen if project or session names are sensitive.

A prior sample found all 12 reasoning and message items complete at first observation. The [integration notes](INTEGRATION.md) explain why Running can span several phases. The [status guide](STATUS_MOTION.md) documents the evidence for each display.

## Tests and collaboration

Design, engineering and QA agents worked in parallel with a lead integrating their work. The project moved from a pose for each tool toward stable trades after local observations showed that many live turns only exposed Running. The interactive demo was retired in 1.6.4. The README uses the same SwiftUI rows with isolated sample data.

Version 1.7.2 passed 107 tests and 274 packaged checks. A regression test replayed 24 alternating updates across six sessions in three fictional projects. The list kept its order as new output arrived. A new top-level turn moved its session and project to the front. See the [1.7.x QA report](QA_V2.md) and [collaboration record](EXPERIMENT_REPORT.md).

## Dock behavior

Settings stays open when switching the Dock icon on or off. The menu bar remains available. After two visibility failures during 1.7.1 testing, the revised panel passed eight Dock hides with no visibility or focus gaps across 966 samples. The [earlier QA report](QA.md) records the previous approaches and their limitations.

## Try the preview

The source targets macOS 14 and later. Local builds were tested on Apple silicon and use an ad hoc signature without Developer ID signing or notarization. Download the [1.7.2 release](https://github.com/XtraLuck21/pocket-hardhats/releases/tag/v1.7.2) or build from source on a Mac with Xcode and its command line tools.

```sh
Scripts/build.sh --clean
open "dist/Pocket Hardhats.app"
```

See [installation and usage](INSTALL.md) for upgrading an existing copy and reopening it from Finder. Pocket Hardhats is an independent project.
