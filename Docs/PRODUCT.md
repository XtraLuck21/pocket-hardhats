# Pocket Hardhats

[Version history and release status](CHANGELOG.md)

Glance at the menu bar to see what Codex is doing. Click the hard hat to open a native popover about 360 pt wide. Sessions with a detected request for input appear first. Projects collapse individually, and each session keeps a consistent pixel worker.

Workers keep their trade during active work, raise a sign for input, show a check flag for unread results, rest when idle and look confused on error. Unknown activity has a neutral pose. The app supports light and dark appearances and Reduce Motion.

The only live provider reads local data without modifying it. Insufficient evidence produces Unknown. The app stores no conversations. The README shows a looping illustration rendered offline with fictional sessions. It has no productivity scores and installs no background service.

Deliverables include a runnable macOS app, source code, visual previews, installation instructions, known limitations, independent regression results and a record of the collaboration.

## Characters · [1.9.0](https://github.com/XtraLuck21/pocket-hardhats/releases/tag/v1.9.0)

Choose People (default) or [Animals](Previews/animals.gif) under Settings → Characters. The choice persists across launches. The original automatic trade determines the default species. Changing the current trade or receiving a result does not replace that animal. Right-click to select a species or hardhat color. An explicit animal helmet overrides the species palette until the appearance is reset. Shuffle and Reset Worker affect the shared trade and the selected character style only. The Dock icon and menu bar hardhat stay unchanged.

## Dock and Settings · [1.8.2](https://github.com/XtraLuck21/pocket-hardhats/releases/tag/v1.8.2)

While running, the app keeps its Dock icon and menu bar hardhat. The Dock icon reopens the crew or brings an open Settings window forward. The gear opens a reusable settings panel with language, appearance, character style and a Finder shortcut. Closing Settings leaves the app running. Quit to end monitoring.

## Project names · [1.8.1](https://github.com/XtraLuck21/pocket-hardhats/releases/tag/v1.8.1)

Active and Recent display the Codex project name across registered working directories. A project keeps its identity when renamed, and two projects with the same name remain distinct. Hover over a section to see its visible folders. When project ownership is unclear, the section uses the working directory.

## Open in Codex · [1.8.0](https://github.com/XtraLuck21/pocket-hardhats/releases/tag/v1.8.0)

Click a worker in Active or Recent to open its main conversation. A separate 44 × 64 pt disclosure control toggles children. Only a main conversation can prompt the user or flag a result. An accepted main-row request dismisses that turn’s Ready reminder. A child click is navigation only. Subagents retain roles, trades and timers, with confirmed work shown as Running and terminal turns as Ended. Unknown remains available when the evidence is insufficient.

## 1.7.2

The [Moon Mail preview](Previews/team.gif) shows the three states together. The menu bar prioritizes Needs Input, then Ready, then Running across projects. The popover keeps workers in their session families. Within the running group, newer top-level turns come first. Output and child tasks no longer shuffle the list. A green flag persists until the unread evidence clears or a new turn takes precedence. The latest turn includes any time spent waiting. See [the status guide](STATUS_MOTION.md) for the complete mapping.

The sections below record how earlier versions evolved.

## 1.1

The local view shows which sessions are still active. Each project can have multiple main sessions. Expand a main session to see its subagents. The whole group remains visible while any member is active. The default view hides fully ended sessions, which remain accessible in Recent.

The current turn supplies evidence for Running, Ended and Error. The app distinguishes ongoing reasoning and writing from recently completed activity. A gap with no unfinished item provides no evidence of thinking.

## 1.2

A disk image supports drag-and-drop installation. Launching the app opens the crew popover. Monitoring continues after dismissal. For a detected structured question, the menu bar shows the number of workers waiting for input and the popover prioritizes the relevant session. Replies stay in Codex. Pocket Hardhats copies neither questions nor answers.

## 1.3

English is the default. Switching between English and Simplified Chinese takes effect immediately and persists across launches. All built-in text and demo data follow the choice. Local names remain unchanged.

The app retained its existing identifier and icon. The [naming, visual design and batch organization proposal](BRAND_AND_SESSIONS.md) served as an offline comparison and made no changes to real sessions.

## 1.4

The app adopted the name Pocket Hardhats, localized as 口袋工地 in Simplified Chinese. It kept the 1.3 icon, pixel workers and menu bar behavior. Projects display the names supplied by Codex. Only confirmed subagents receive role labels. The hierarchy remains project, main session and subagents. No topic groups, aliases or automatic summaries were added.

## 1.5

The gear button opens a reusable Settings window with Language, Show in Dock and Launch at Login. Both new switches defaulted to off. Closing Settings leaves the app running. Worker designs, status detection and animations stayed the same. The staggered movement comparison was an offline study.

## 1.6

Appearance options now include System, Light and Dark. Show in Finder at the bottom of Settings locates the running app, including a copy installed for the current user. A study of fixed worker actions remained offline and did not change the workers, statuses or alerts in the app.

## 1.6.1

The app launches manually. This release removed the login item feature introduced in 1.5. Switching off Show in Dock kept the existing Settings window usable. Activity still determines the worker’s action. Proposals for fixed tools and timed rotation remain on hold. [Status and motion](STATUS_MOTION.md) documents the evidence and limits for each state.

## 1.6.2

Turning off Show in Dock saves the choice immediately. With Settings open, the app explains that the Dock icon will disappear when the window closes. Turning the switch back on cancels the pending change. Hiding, minimizing or switching away from Settings leaves the window alone. If the app quits with the change pending, the next launch uses the saved preference.

## 1.6.3

Show in Dock now takes effect with Settings still open. Turning it off keeps the menu item available. The action no longer depends on closing or minimizing Settings. The repository has an English landing page with a link to the Simplified Chinese version and a reciprocal English link. These links do not change the app preference.


## 1.6.4

Both development and packaged builds open directly on local activity. The interactive demo, source switch, manual activity cycling and scenario controls were removed. Recent and Active remain available. The English and Simplified Chinese README files each show an animated crew rendered with the same SwiftUI view. The retired sample command exits before app initialization to protect users who might otherwise reveal private names during a presentation.

## 1.6.5

The Swift package, target, tests, build commands and preference keys now share the PocketHardhats name. The production bundle identifier is `local.pockethardhats.companion`. The footer keeps history, settings, pause and quit. The redundant access label has been removed in both languages. Activity queries remain read-only.

## 1.7.0

Each session receives one of six trades. Users can right-click to change it, pick a helmet, shuffle the outfit or reset the worker. The title, project, agent role and activity still come from Codex. The latest turn has a running or frozen total and pending requests have a separate wait clock. A confirmed unread completion stays visible until Codex marks it read or another turn supersedes it. The [status guide](STATUS_MOTION.md) covers scope and priority.

## 1.7.1

Shuffle now changes the trade, helmet, face palette and work clothes together for one worker. The original automatic assignment remains available. A question keeps priority over a simultaneous unread result in the menu bar. Both remain in the expanded list.
