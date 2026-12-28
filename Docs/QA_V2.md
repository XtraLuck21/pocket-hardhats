# Pocket Hardhats QA · 1.9, 1.8 and 1.7

[1.9.0 release checks](#release-verification-for-190) · [1.8.2 release checks](#settings-window-in-182) · [1.8.1 release checks](#release-verification-for-181) · [1.8.0 release checks](#release-verification-for-180) · [1.7.1 build and menu checks](#build-17-regression) · [Installation and README checks](#installation-and-readme-checks)

## Release verification for 1.9.0

The [1.9.0 release](https://github.com/XtraLuck21/pocket-hardhats/releases/tag/v1.9.0) ships build 25 for Apple silicon. The tests used local synthetic sessions on macOS 26.6. No live Codex detection or Intel compatibility claims follow from these checks.

- **Automated tests** · 117 XCTest cases passed. Tests cover all 36 animal and trade pairings in both themes, selection and persistence, reminders, stable expressions and open eyes at rest. Comparing builds 24 and 25 across six animals, eight helmet colors and two themes showed exactly four eye pixels changed per resting image.
- **Packaged app** · 44 smoke assertions and 190 interaction assertions passed. For the four desktop scenarios a temporary runner used macOS Launch Services to open the same packaged app with the original test arguments and fixtures. Each scenario selected Animals, switched back to People, reopened Settings and closed it with Command-W. The receipt, database integrity, watcher and project grouping checks also passed.
- **Settings caveat** · The first run of `Scripts/qa.sh` launched the executable directly and stopped at `Command-W closes reopened Settings`. A second direct-launch run passed the first three desktop scenarios but stopped in the fourth. The panel was visible and key but was not the main window (`settings remains frontmost after initial presentation`). The Launch Services run used the same assertions. The cause remains unconfirmed. These results do not establish a general fix for Settings focus.
- **README media** · The eight People and Animals GIFs cover English and Simplified Chinese in both themes. Each loop is 720 × 924 pixels, 48 frames and eight seconds. All five illustrated workers move in every GIF.
- **Distribution** · The DMG passed `hdiutil verify`. The read-only mounted app passed strict ad hoc signature verification and matched the accepted installation byte for byte. The app lacks Developer ID signing and notarization. See the [install guide](INSTALL.md) for the SHA-256 checksum and first-launch limitations.

## Animal characters in 1.9.0 (local build 23)

- **Build and regression.** The clean Apple silicon build passed strict ad hoc signature verification. Separate final checks passed 115 XCTest cases, 44 smoke assertions across two launches and 190 desktop interaction assertions across four synthetic scenarios. All four selected Animals in Settings, returned to People and checked focus after reopening.
- **Focus limitation.** Direct binary launches intermittently failed the initial foreground check after both character switches succeeded. The visible panel sometimes lacked key and main status, and sometimes had only key status. The installed 1.8.2 app also failed the direct-launch control. Two attempts to promote the panel during key transitions or clicks were unreliable and were discarded. The four final interaction runs launched via macOS Launch Services using the same assertions and synthetic fixtures. The app retains its existing window policy. These runs do not establish a general fix for focus loss.
- **Artwork.** Tests exercised all 36 animal and trade pairings in two themes. The initial hauler cycle had only six distinct frames for the bear and penguin. Delaying the parcel movement corrected the repeated poses. A separate local comparison aligned the start phases of the six original light-mode B samples. All 288 source frames matched the reference pixels. The other pairings have no original B reference.
- **Synthetic previews.** The final app rendered English and Simplified Chinese in light and dark appearances. All four animal GIFs measured 720 × 924 pixels with 48 frames over eight seconds. Each of the five worker rows changed during the loop. Session data in these previews is fictional.
- **Scope.** The local installation was backed up, updated and launched with Animals selected. The executable matched the tested binary. These tests do not verify detection against live conversations. No release was published.

## Settings window in 1.8.2

The [1.8.2 release](https://github.com/XtraLuck21/pocket-hardhats/releases/tag/v1.8.2) ships build 22. It uses a regular application policy from launch and has no runtime Dock policy switches. The previous visibility choice is ignored. The menu bar and Dock stay available after closing Settings.

- **Distribution.** The Apple silicon disk image passed checksum verification. A read-only mount confirmed the Applications shortcut, the ad hoc signature and a byte-for-byte match between the packaged app and the tested personal installation. The app has no Developer ID signature or notarization.
- **Investigation.** A plain window in an early build appeared without key focus when a different app held the foreground. The failure reproduced on a background launch with a unique app identifier. A traced running-application activation request returned false on the active Space. Foreground runs could succeed. Those checks used synthetic button events, so they cannot establish the cause of every 1.8.1 failure.
- **Change.** A reusable panel can take keyboard input without requiring another app to yield the menu bar. It can also become the main window. Opening Settings makes one activation request when needed. No delayed callbacks restore focus or keep the window floating.
- **Regression.** The final clean build passed 110 XCTest cases and 226 packaged assertions in a single run (44 smoke, 182 interaction). Tests for the removed switch were retired. The four English and Simplified Chinese list and input scenarios checked main and key status, visibility, clicks, Command-W, reopening and access to the menu bar. Both smoke runs checked regular activation, including one with the old preference set to false.
- **Repeated opens.** A separate background launch of the packaged app ran 100 close and reopen cycles against a synthetic project. Half included a reopen callback immediately after presentation. The other half only invoked the Settings action. Each checked key and main window status, visibility and app activation at 350 ms and again after another 700 ms. No window key resignation or application deactivation was observed within these intervals.
- **Limits.** These are in-process tests on one Mac. They do not measure every rendered frame, other macOS versions or all combinations of full-screen and multi-display Spaces. Intentional user switches to a different app should still move focus away.

## Release verification for 1.8.1

The [1.8.1 release](https://github.com/XtraLuck21/pocket-hardhats/releases/tag/v1.8.1) ships build 21. The release build passed 118 XCTest cases. The packaged smoke checks passed 46 assertions. Four isolated English and Simplified Chinese interaction scenarios passed 246 assertions in total. These results combine separate runs. The disk image passed checksum verification. A read-only mount confirmed that the app matched the release build byte for byte, passed strict ad hoc signature verification and included an Applications shortcut alongside it. The earlier personal installation was a separate build of the same source.

**Known focus issue.** Two end-to-end attempts stopped at Settings focus checks, once when hiding the Dock icon in Simplified Chinese and once when reopening Settings in English. The same issue occurred in 1.8.0. The isolated checks used the original thresholds and a pause between scenarios. This release does not fix the intermittent focus issue.

### Local project grouping checks

Build 21 passed a clean production build, 118 XCTest cases and 292 packaged checks (46 smoke and 246 interaction assertions). The installed executable matched the tested binary, passed strict signature verification and launched from the personal Applications folder.

- A scoped read with the production provider matched both screenshot sessions to the expected project header in English and Simplified Chinese. No conversation text was used.
- A separate packaged probe used two running synthetic sessions in distinct folders. Adding both roots to one project changed the project count from two to one while keeping both sessions active. Finishing one left the other active.
- Synthetic coverage includes renames while collapsed, shared folders, same-name projects, missing metadata, directory-scoped diagnostics and a linked child outside the recent window. Multiple active roots of one live project remain unverified.

## Release verification for 1.8.0

The [1.8.0 release](https://github.com/XtraLuck21/pocket-hardhats/releases/tag/v1.8.0) ships build 20 for Apple silicon. The locally mounted disk image passed checksum verification. The app passed strict ad hoc signature verification, and the executable matched the tested personal installation byte for byte. The installer includes an Applications shortcut. No Developer ID signature or notarization is included.

- **Live check.** With three real subagents running, the user confirmed that only the main row showed the question sign and both row types returned to the correct conversation. The main turn returned to Running after the reply. Ready scope and failure handling used synthetic tests.
- **Release checks.** All 114 XCTest cases and 46 packaged smoke assertions passed. Four isolated interaction runs against the shipping executable passed 246 assertions in total, covering the English and Simplified Chinese worker lists and input scenarios. The eight Dock transitions in those runs had no sampled focus or visibility gaps.
- **Intermittent focus issue.** Earlier end-to-end attempts stopped at Settings focus checks during Dock changes or when reopening Settings. A separate clean rebuild also showed a focus failure, then passed the same 56-check input scenario in isolation. The release checks above combine separate runs. The cause of the intermittent failures is unresolved. The focus thresholds were unchanged.

## Local build 20 regression

The user tested navigation in build 19 and confirmed that both main and child rows opened the main conversation. The live question cleared after the user replied. All three subagents completed and none had a read receipt after the retry interval. The user chose to restrict interaction reminders to main conversations.

Build 20 passed a clean production build, 114 XCTest cases and 292 packaged assertions with isolated local data. The first development run exposed an incorrect SQLite bind index during the question filter change. Explicit parameter numbering fixed it before the clean run.

- The same receipt on a child and a main thread produced zero and one Ready flags respectively. An ignored child receipt did not reopen a collapsed family. A later main receipt did.
- A structured child question did not raise a wait clock or promote the project. Main questions continued to surface and clear after a reply. Both localized popovers kept the three running workers counted despite a child receipt.
- A nested click opened the main route without creating an acknowledgement. A main click acknowledged only that turn. Navigation callbacks in automated tests were isolated from the live desktop client.

## Local build 19 regression

Version 1.8.0 passed a clean production build, strict ad hoc signature verification, 113 XCTest cases and 292 packaged smoke and interaction assertions. The suite ran with synthetic SQLite homes. The application received native mouse events, with a test handler intercepting outbound links.

- English and Simplified Chinese checks covered the avatar, timer, child row and Recent. Each sent one main conversation URL and dismissed the popover. Opposite corners of the 44 × 64 pt disclosure control and the worker menu sent none. The child Ready flag survived folding. After opening that child, the menu returned to three running workers and stayed there across refreshes.
- Model tests covered nested routes, invalid targets, same-title sessions, collapsed families, per-turn persistence, duplicate requests, failed launch and a new completion arriving during a launch. A question continued to take priority over Ready.
- The first run lost Settings focus on reopening with the popover visible. A reopen request while Settings is visible now raises that window. All four packaged interaction runs passed with an explicit reopen event in the regression check.
- Separate local check with the running Codex client used only this project's current thread and three direct child identifiers. All four routes resolved to the current main thread. macOS accepted the main link without restarting the client. This check does not verify the rendered destination, a cold start or window selection across Spaces.

## Local build 18 regression

Version 1.7.2 passed 107 XCTest cases and 274 packaged smoke and interaction assertions. The two new SQLite regressions first reproduced incorrect ordering on 1.7.1. The same cases passed on the updated build.

- Three projects with the same folder name and two independent sessions each received 24 alternating metadata updates. The raw index leader changed after each write. The displayed projects, sessions and menu selection retained their expected order. A new top-level turn then moved its project and session to the front.
- A child question promoted its parent and project. Replying restored both positions. Additional cases covered nested agent starts, simultaneous alerts, completion order and missing timestamps.
- English and Simplified Chinese SwiftUI renders used a fixed clock and three permutations of four workers. Row identifiers matched exactly. The bitmap comparison allowed one level per channel for rounding after a byte-level check found a maximum difference of one on a 0–255 scale.

The concurrency fixtures used isolated SQLite databases. They did not modify live Codex sessions. The personal installation was restarted and verified against the tested binary.

## Independent QA for 1.7.0

**Pass on 23 December 2026.** QA independently ran `Scripts/qa.sh` on the packaged 1.7.0 build 16. The script exited 0. The executable SHA-256 was `35416e8103ddb9637f7204c2948b029421c0ec415da3dc8aec241d7eab2ac2ef` before and after the run. Strict signature verification, localized metadata and version checks passed.

| Check | Result |
| --- | --- |
| XCTest | 100 tests passed, including 13 independent CrewV2Tests |
| Packaged smoke | 44 assertions passed across English and Simplified Chinese |
| Packaged interactions | 208 assertions passed across four launches |
| Receipt probes | Four synthetic receipt states and the 32-worker boundary passed. Database hashes stayed unchanged. |
| Exported previews | 11 PNGs and three GIFs per language. Each GIF had 48 distinct 720 × 924 frames and looped every eight seconds. |

The two 30-worker runs passed 54 assertions in English and 52 with Simplified Chinese and Reduce Motion. Each input-request run passed 51. All four sent a secondary mouse click to the worker row and observed a native menu. The harness invoked the captured menu items through AppKit to change trade, choose a helmet, shuffle the appearance, return to automatic assignment and reset the worker. This checks the menu handlers and row hit target. It does not simulate pointer movement through each submenu.

The isolated watcher saw three running workers become zero before the ten-second fallback poll. Ended workers went from 26 to 29. A separate store test verified that an unread child reopened its collapsed family, then disappeared from the attention list after a read receipt. Its assigned trade remained available in history. QA also inspected the English overview, collapsed team, Chinese dark team and both corrected local input images.

**Limits.** The independent run used synthetic project data, fixed previews and isolated preferences. No installed instance or real Codex sessions were involved. Availability of compatible receipt metadata in a user's installation remains unverified by this suite. During eight Dock toggles, Settings stayed visible in all 920 samples. Seven samples showed transient keyboard focus loss. Every toggle generated a key-window resignation and an application deactivation notification. The longest measured key-window gap was 33 ms against the 50 ms test limit. All eight subsequent test clicks reached the Finder callback.

## Reproduction

On a signed-in macOS desktop, build the app with `Scripts/build.sh` and run `Scripts/qa.sh` from the repository root. The script checks the distribution bundle in `dist` and keeps generated previews and synthetic databases in a unique directory under `.build-qa`. Run without `--live` for this regression.

For a focused check of the display model and worker preferences, run `Scripts/swift-local test --scratch-path .build-qa --filter CrewV2Tests`. The tests inject fixed snapshots and use an in-memory preference store. Reconstructing the store with the saved values simulates relaunch without touching the installed app.

## Acceptance checks

- **Open in Codex.** Check both lists, nested child routing, the separate disclosure target, keyboard focus when reopening Settings and failed launch. A new result arriving while a link opens must keep its flag.

- **Elapsed time.** Exercise English and Simplified Chinese at subminute, minute, hour and day boundaries. Total turn duration includes waiting time. The wait counter starts at the request for input. Completion and failure freeze the total. Missing or inconsistent timestamps must not create a duration.
- **Ready results.** A completed unread result should stay visible below requests for input and above running sessions. Check that child receipts cannot promote the group, trigger Ready or clear a main conversation’s flag. Only main conversations can request user input. Neither the running count nor the waiting count should increase. The packaged probe uses a synthetic receipt for the latest turn, a valid earlier unread turn, a cleared receipt and a stale receipt. It checks the database hashes before and after each read.
- **Worker customization.** Exercise two crews with the same project basename and workers sharing a name. Compare the six default occupations across reordered snapshots. Change a single worker's occupation and appearance, restore from saved values and reset the worker. Verify that coworkers, role metadata, the original name and requests for input remain intact.
- **Regression.** Verify the bundle metadata, localized names, signature, menu bar, popover, history filter, parent and project disclosure controls, Settings, appearance, Dock transitions, reduced motion, local change detection, split history keys and structured waiting state.

## Defects found and retested in 1.7.0

1. **A ready child lost its family at the history limit.** A synthetic project contained 32 sessions. Its only unread child fell within the latest 30 records. Its parent and sibling fell outside that window. The initial provider returned 30 workers and put the child in its own session. After the engineer extended family discovery to ready workers, the same database returned 32 workers with the child and sibling under the parent. The packaged probe now checks this case.
2. **The context menu obscured a row in exported images.** The first integrated run passed the existing automated assertions. Visual review found a yellow placeholder with a red prohibition mark where the waiting worker should have appeared. SwiftUI's offscreen renderer had attempted to render the native context-menu overlay. The lead limited that overlay to the real hosting controller. QA added a pixel regression in `ProviderTests` and inspected both corrected language variants. On an eight-pixel grid, 1,242 of 4,590 samples in each original image matched the yellow range. Only 8 of 4,590 did after the fix. Both corrected rows showed the worker, original name, waiting age, current attention label and total duration.


## Build 17 regression

The lead ran the packaged suite in an isolated build directory with synthetic inputs. An early fixture change exposed an extra worker in an unrelated test. The mixed-state sample is now opt-in. Two runs also reproduced a brief Settings visibility failure during a Dock switch. The targeted panel and activation changes were followed by a clean build and another full run with the original visibility threshold.

Build 17 (executable SHA-256 `4dab215c37e99488b24dd3e92380400b1554cc3c707a686e58a32f63f63851a1`) passed 101 XCTest cases and 274 packaged smoke and interaction assertions. Both language runs verified that a simultaneous question and unread result displayed only the question count in the menu bar. Model tests verified the transition back to the unread count. Four native menu runs checked the localized Shuffle action and changes to the trade and all colors. Unit tests covered all 96 starting styles, persistence, per-worker isolation and reset. Eight Dock hides produced 966 samples with zero sampled visibility or focus gaps. This was a local regression run, not a frame-by-frame recording.

## Installation and README checks

The lead verified a personal installation of 1.7.1 (17). The running 1.7.0 project copy quit normally. The previous 1.6.5 personal copy was backed up. The installed executable matched the tested build byte for byte, passed strict signature verification and was the only Pocket Hardhats process observed after launch.

The documentation change uses a fixed Moon Mail fixture. A separate source build produced the previews without replacing the installed app. The source suite passed all 102 XCTest cases, including a new check for one waiting worker, one unread result, three distinct running trades, five different helmets and all five rows visible in both languages. The four light and dark README GIFs each measured 720 × 924 pixels with 48 distinct frames, an eight-second loop and movement in every worker row. These synthetic visuals do not measure live detection coverage.
