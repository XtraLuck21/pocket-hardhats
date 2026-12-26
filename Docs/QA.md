# Pocket Hardhats QA report

The independent QA agent began testing the project on December 22, 2026, on Apple Silicon with macOS 26.6 and Swift 6.3.3. The first two rounds used Codex CLI 0.179.0 and 0.180.0-alpha.5 respectively. **Live activity recognition remains PARTIAL.** The interactive demo was removed in 1.6.4. Earlier results refer to historical builds. No critical defect prevented local use. Each result below applies to the named release. Executable digests are the first eight hexadecimal digits of SHA-256.

For versions 1.7 and 1.8, see [worker customization, receipt priority and current regression results](QA_V2.md). The versioned reports below describe earlier builds.

## Reproduce the current checks

From the project root in a signed-in macOS desktop session, build a locally signed app and run the synthetic suite.

```sh
Scripts/build.sh --clean
Scripts/qa.sh
```

For XCTest alone, run `Scripts/swift-local test --scratch-path .build-qa`. The optional live check reads metadata scoped to the current working directory. It prints counts and a diagnostic note and exits with code 1 if no sessions are visible. Use `Scripts/qa.sh --live` to include it in the suite, or run the probe separately.

```sh
"dist/Pocket Hardhats.app/Contents/MacOS/PocketHardhats" --probe --project "$PWD"
```

Versions through 1.3.0 used the original binary path for the same probe.

## 1.0.0 · Initial acceptance

At 17:54 QA independently ran `Scripts/qa.sh --live` against a clean arm64 release, executable `23b19080`. Exit code 0. All 20 XCTest cases, 20 smoke assertions, and 26 interaction assertions passed. An independent optimized XCTest build during integration also passed all 20 cases.

| Area | Results |
| --- | --- |
| Window interactions | 14 checks in normal mode and 12 with Reduce Motion. AppKit clicks exercised collapse, expand, workers, scenes, source switching, return to demo, and dismissal. Normal mode also covered pause and resume. |
| 30-worker project | A temporary `CODEX_HOME` directed the packaged provider to synthetic databases. The probe counted one researcher, one implementer, one running worker with uncertain activity, one error, and 26 idle. It reported no false waiting or testing states. The scrolling popover went from 500 pt to 136 pt and back to 500 pt. Both database checksums stayed unchanged. |
| Live comparison | The final probe counted two of four workers running and two idle. A separate read-only query of the latest turns then found two `inProgress` and two `completed` rows. |
| Rendering | Six PNGs retained the initial dimensions. QA reviewed both appearances. The 720 × 876 demo GIF had 12 distinct frames in a two-second loop. |

### Evidence by component

- **Grouping, identity, and demo.** Four XCTest cases covered identical names in separate directories, input priority, stable worker identity across activities, scene rotation, individual changes, wraparound, and invalid IDs.
- **Storage and boundaries.** Twelve XCTest cases used synthetic SQLite databases to cover missing or damaged files, missing history, archived and internal review filters, scope and limits, bound parameters, conflicting timestamps, stale activity, evidence for each status, aliases, lock timeouts and recovery, concurrent uncommitted WAL writes, and fallback without sidecars. Ordinary database files remained byte-identical after reads. Rapid source changes preserved the demo and 30 workers triggered scrolling.
- **Rendering and state.** Four XCTest cases traversed 7 actions × 96 identities × 12 frames, checking loops and visual differences. Tests covered the 18 pt template icon, dark outline caching, collapse, automatic expansion for new input, and motion preferences. Finite variants allow two sessions to share colors.
- **Bundle.** QA checked the property list, `LSUIElement`, executable, and local signature. Two independent smoke runs passed 10 checks each, one normal and one forcing Reduce Motion. The real status button opened a visible 360 pt popover. Checks included motion, grouping, collapse, scene changes, waiting priority, pause, and close.
- **Visual review.** The first release exported six distinct PNGs at 720 × 876 expanded and 720 × 608 collapsed. QA checked light and dark mode, waiting highlights, the error expression, idle poses, and retained attention indicators after collapse.
- **Local source.** At 17:50 the first release scoped to the original project directory showed one project, four sessions, three running with uncertain activities, and one idle. Independent read-only aggregation of the latest turns yielded three `inProgress` and one `completed`. Both excluded review threads. QA did not read conversation bodies.

### Defects and handoffs

- A symlink in the macOS temporary directory path caused 15 failed assertions. Engineer resolved the selected directory and rejected symlinks on the database files. The original path and the dedicated regression both passed.
- Advancing three frames at a time with the popover closed skipped the blink on frame 10, leaving some active menu icons static. Lead changed the step to one frame. Timer and frame-difference checks passed.
- Dark backgrounds obscured boot outlines. Designer revised them. New dark screenshots and cache-isolation checks passed.
- A live probe included an internal review thread. Engineer added a source filter. Old and new database schemas and the scoped live check passed.

## 1.1.0 · Active sessions and local activity

At 22:09 QA independently ran `Scripts/qa.sh --live` on a clean arm64 release, executable `7925861f`. Exit code 0. The local signature, 33 XCTest cases, 20 smoke assertions, and 36 window interaction assertions all passed.

- Both smoke runs passed 10 checks. Normal interactions passed 19 and Reduce Motion passed 17. AppKit mouse events exercised workers, scenes, main-session collapse and expansion, recent history, long-list collapse and expansion, active-only filtering, source changes, and dismissal. Normal mode also tested pause and resume.
- A synthetic project contained 27 sessions and 30 workers. With only two checkpointed main databases in a separate directory, the release counted 3 running, 26 ended, and 1 error. Checksums and directory entries stayed unchanged after the probe and two interaction runs. A five-second `--watch` on a separate fixture copy received the commit before the ten-second fallback poll. Active sessions dropped from 1 to 0, running workers from 3 to 0, and ended workers rose from 26 to 29.
- The package exported nine distinct PNGs and one looping GIF. QA reviewed both appearances for a parent and three subagents. Counts and summaries remained visible at 720 × 796 expanded and 720 × 412 collapsed. The 720 × 876 GIF contained 12 distinct frames over two seconds.
- The live release probe counted two of four workers running and two ended. Independent read-only SQL then found two `inProgress` and two `completed` rows. During a 20-second debug watch, recent reasoning counts changed. This only established recent activity. QA verified current thinking and writing with synthetic data alone.

### Four acceptance priorities

| Goal | Independent evidence |
| --- | --- |
| Read after activity stops | QA created one ended record, enabled WAL, and checkpointed fully. The old package read one worker with sidecars and failed with just the main databases. The new package recovered one ended worker from the same two files. Other cases included a single remaining sidecar, inconsistent page counts or header counters, uncommitted writes, locks, special characters in paths, and unchanged bytes and directory entries after reading. |
| Keep members in one session | Tests covered the parent, nested agents, waiting priority, parent-first ordering, missing parents, cycles, duplicate names, and project boundaries. With an active child beyond the latest 30 records, fresh and cached reads both missed an ended sibling and a descendant. Engineer filled in the relationship tree. Both regressions passed while archived, review, and other-project threads stayed excluded. |
| Show active sessions first | An active parent retained ended members of its session. Recent history included other inactive sessions. After everyone ended, the active list emptied and history remained accessible. Source changes cleared collapse and filter state. Late local reads could not replace demo data. |
| Detect running and ended transitions | Both synthetic WAL files underwent creation, in-place writes, deletion, recreation, watcher stop, and restart. After one initial manual read, SQLite commits took the UI model from ended to running to ended. Tests covered unfinished and completed phases within 15 seconds and fallback on expiry. Completed reasoning or output could be described only as recent. |

The 33 XCTest cases comprised 7 model and demo tests, 21 provider and state tests, 4 rendering and interaction-state tests, and 1 watcher lifecycle test. Art coverage spanned 10 actions × 96 identities × 12 frames. Fixtures lived in the project's `.build-qa` directory. Live checks used only status, type, time, and relationship metadata from the original working directory.

At 22:07 a debug probe showed one project with four workers, three running and one ended. Independent read-only SQL returned three `inProgress`, one `completed`, and three parent-child links. Counts changed during handoffs.

### Scope of the first two rounds

See [integration notes](INTEGRATION.md) for local source coverage. These versions could not reliably identify testing or waiting. Research and implementation passed with synthetic events only. QA did not observe live unfinished examples. Smoke tests used AppKit `performClick` to open and close the actual popover and drove scenes and collapse through the store. Separate interaction tests sent AppKit mouse events to the application's own windows. QA had no cross-process Accessibility grant and neither recorded physical mouse input across processes nor changed system preferences. Intel, other macOS versions, Developer ID notarization, and long-term energy use were outside scope.

## 1.1.1 · Cross-project fix

At 22:16 on December 22, 2026, Lead ran the extended `Scripts/qa.sh --live` on executable `8e19b0cd`. Exit code 0. All 37 XCTest cases, 20 startup smoke assertions, and 36 interaction assertions passed. New cases covered concurrent projects, a changed history key for one thread, records outside the recent list, cached reads, an identifier owned by another thread, and unknown status when the new history was absent. After one synthetic project ended, the packaged probe's active-project count fell from two to one. See [integration notes](INTEGRATION.md) for the live comparison. Lead performed this check without an additional independent run.

## 1.2.0 · Structured questions and installer

On December 22, 2026, QA independently checked the existing build, executable `066935ad`. QA left the installed instance untouched and used no real Codex data.

- **Six of six independent probes passed.** QA built SQLite WAL fixtures inside the project and isolated them with a temporary `CODEX_HOME`. An empty question list, asynchronous structured question, later tool activity, user message, second question, and turn completion produced `waiting` counts of 0, 1, 1, 0, 1, 0 respectively. The probe omitted the synthetic question title. Approvals and arbitrary natural-language questions remained unverified.
- **The installer passed independent verification.** `hdiutil verify` confirmed the DMG checksum. After a read-only mount, the app in the image and the app in `dist` both passed `codesign --verify --strict --deep`. The executables matched byte for byte. QA unmounted the image. The app used an ad hoc signature and the outer DMG was unsigned. No Developer ID signature or notarization was established.
- **Lead's run.** QA reviewed `.build-lead/qa12.log`, which recorded 41 XCTest cases with zero failures and 76 PASS lines including the waiting count and session priority. QA did not repeat the full GUI suite for this version.

## 1.3.0 · English and Simplified Chinese

On December 22, 2026, QA independently ran `Scripts/qa.sh` against project-local fixtures without `--live`. The script launched separate test instances in default English and explicit `--language zh-Hans`. QA left the installed app and real sessions untouched.

- Nine additional XCTest cases covered English fallback for missing or invalid preferences, switching languages, five demo scenes, ten worker states, retained collapse and pause, native menu selection, database notices, bilingual empty states, and original Chinese and English session names. A user-defined name matching an automatically generated name confirmed that only missing names received localized placeholders.
- An in-memory `UserDefaults` substitute stored language before reconstruction of the defaults and `CrewStore`. Smoke tests invoked `NSMenu.performActionForItem` and checked the menu bar and demo together. QA called the app's Finder reopen callback directly. No Finder action or restart using real preferences took place.
- QA inspected ten bilingual fixture images covering empty results, unavailable index, unavailable history, no active sessions, and input required. The demo review covered both appearances, parents and children, collapse, and the footer gear. The reviewed copy fit at 360 pt. Both languages retained the original name.
- The first interaction runs failed at project collapse and source switching. Four focused runs passed after disabling test animation. Engineer isolated focus loss, waited for layout, and added diagnostics. Two subsequent clicks in the gap between the Chinese recent-history icon and label failed with correct focus and dimensions.
- Engineer made the full footer label and icon rectangle clickable. The script retained the failing Chinese coordinate `x=120` alongside normal `x=133`. Both recent and active-only controls passed.

**Final acceptance at 22:55.** Executable `b7b0f885` passed signature verification. QA's independent run exited 0 with 50 XCTest cases, 28 smoke assertions, and 68 interaction assertions passing. Nine PNGs per language differed across each corresponding scene. Both 720 × 876 animations looped over 12 frames in two seconds. Local fixtures yielded ten additional test images. QA checked the gear, menu items, and selection actions separately without navigating the system menus with a physical mouse.

## 1.4.0 · Pocket Hardhats

On December 23, 2026, QA independently verified `dist/Pocket Hardhats.app` build 6, executable `471b7585`. Strict signature verification passed. `Scripts/qa.sh` exited 0 using synthetic data without `--live`. QA left the user's installed instance and preferences untouched.

- All 54 XCTest cases passed, including four new role tests. All 32 smoke assertions and 68 interaction assertions passed across English and Simplified Chinese. Coverage included menu switching and restoration, 30 workers, collapse, history, Reduce Motion, footer hit areas, and dismissal of structured questions after a user reply.
- An independent source-level SQLite fixture kept a parent and three subagents together. Both languages preserved custom names, including a parent named after the original app. An explicit role took priority over a recognized final path component. Nicknames and ancestor paths could not supply a role. A waiting subagent retained its role in the localized second line, equivalent to “QA · Reply in Codex” in both languages.
- QA generated 18 bilingual demo images, ten local fixture images, and two 720 × 876 GIFs with 12 frames each. Spot checks covered both appearances, team layout, pending input, and unavailable index. Titles, counts, and states fit at 360 pt. Subagents retained their names above their roles without new role-based groups.
- QA checked both localized bundle names. The app icon, icon generator, and pixel art source each had the same SHA-256 as in 1.3.0. The original bundle identifier and language key stayed unchanged. QA did not switch the system language to check Finder naming or test an upgrade with real preferences.

## 1.5.0 · Independent Settings window

On December 23, 2026, QA independently ran `Scripts/qa.sh` against build 7, executable `94090cd6`. Strict signature verification passed and the script exited 0. **All 60 XCTest cases, 42 smoke assertions, and 100 window interaction assertions passed.**

- In-app AppKit mouse events clicked the gear, closed the popover, and opened Settings. Repeated requests reused the same window. Selecting each language updated the title. The status item reopened the crew after closing Settings. Two fixture scenarios per language covered 30 workers, Reduce Motion, and waiting for input.
- The isolated process switched AppKit activation policy between `.regular` and `.accessory`. The status item and window passed the visibility checks then in place. In-memory preferences covered persistence, restart, and rollback on failure. See 1.6.1 for the later focus regression.
- Approval messages could wrap differently across languages. The controller gained language-dependent sizing. An offscreen simulated approval checked that content height stayed within 1 pt of fitting height in English, Chinese, and English again. Withdrawal restored the original height.
- The script added version matching and settings screenshot checks. The bundle exported 11 PNGs and one animation per language. Four 880 × 578 light and dark settings images showed the full name, version, language, Dock, and login switches.
- **Launch at Login system verification was PARTIAL.** A simulated service covered enabling, disabling, pending approval, retries, and external status changes. QA did not register or remove a real login item, log out and back in, test upgrades with real preferences, use `--live`, operate the installed instance, or read real sessions.

## 1.6.0 · Appearance and Show in Finder

On December 23, 2026, QA independently ran `Scripts/qa.sh` against build 8, executable `844e6d28`. Strict signature verification passed and the script exited 0. **All 67 XCTest cases, 44 smoke assertions, and 132 window interaction assertions passed.**

- Seven new tests covered following the system on first launch without writing preferences, restoring each of Dark, Light, and System from memory, recovering from invalid values and types, isolating instances, change notifications, bilingual controls, and retaining language and Dock choices.
- Four packaged interactions covered both languages, 30 workers, and input required. Clicking Dark, Light, and System synchronized Settings and the popover and preserved the menu icon's template flag. Both smoke runs checked an actual visible dark popover. Returning to System reset the AppKit override to `nil`. macOS appearance did not change.
- QA reviewed four 880 × 758 bilingual light and dark settings images and two popover images. All three choices, the bundle name, and the Finder button fit without overlap or truncation.
- Four Finder button clicks reached a test double with the running bundle's URL, matching `Bundle.main.bundleURL`. QA did not open Finder to verify selection. Tests used synthetic sessions and a simulated login service and left the user's installed app, login items, and preferences untouched.

## 1.6.1 · Settings focus after hiding the Dock icon

On December 23, 2026, QA independently ran `Scripts/qa.sh` against build 9, executable `0e3cd0f1`. Strict signature verification passed and the script exited 0. **All 67 XCTest cases, 44 smoke assertions, and 164 window interaction assertions passed.**

- Earlier tests called `makeKeyAndOrderFront` before each click and checked only the visibility flag after hiding the Dock icon. They could miss focus loss. Lead reproduced an inactive app and unfocused window on the old implementation with stricter checks. The revised interaction test stopped bringing Settings forward.
- Four runs across both languages, 30-worker lists, and pending input each showed and hid the Dock icon twice. All eight cycles and 24 foreground checks retained the same window, position, and dimensions. At about 450 ms and 1.15 seconds after hiding, QA checked app activation, window focus, visibility, and unexpected popover opening. All eight follow-up clicks triggered the Finder test callback without opening Finder. These checks sampled at fixed times and did not record individual frames.
- Dock tests covered preference restoration, rollback, repeated changes, isolation, notification before changing policy, and keeping closed Settings closed. A simulated Dock failure replaced the approval prompt in the bilingual offscreen resizing test.
- **Launch at Login was removed.** Relative to 1.6.0, `otool -L` and `nm -u` confirmed removal of the direct ServiceManagement dependency and SMAppService reference. Source, tests, executable strings, and four 880 × 628 bilingual light and dark settings previews contained no login control. Previous login results describe historical releases only.
- QA used synthetic sessions and independent processes. User preferences, the installed instance, and existing system login items stayed untouched.

## 1.6.2 · Defer hiding the Dock icon until Settings closes

On December 23, 2026, QA independently ran `Scripts/qa.sh` against build 10, executable `36e8c457`. Strict signature verification passed and the script exited 0. **All 71 XCTest cases, 44 smoke assertions, and 168 window interaction assertions passed.** This run used synthetic data, isolated preferences, and separate test processes without `--live`.

- Four new unit tests verified immediate persistence with a single deferred change, cancellation when switching back on, startup with a saved pending choice, and rollback plus retry after a rejected change. The existing closed-window test now verifies immediate application when Settings is closed.
- In each of four package runs, QA turned Dock visibility off twice. Turning it back on canceled the first pending change. After the second, closing Settings applied `.accessory`, cleared the pending state, and left the status item usable. The switch reflected the selection immediately while the app retained `.regular` during both pending periods. All eight follow-up clicks reached the Finder test callback.
- The test sampled visibility, focus, frame, occlusion, app activation, and hidden state with an 8 ms requested delay between samples during each off click and settling period. It also observed AppKit notifications for loss of key window or app activation. Each observation represents one check of AppKit state. No screen recording or cross-process input was used.

| Scenario | Language | First off | Second off | Gaps | Focus events |
| --- | --- | ---: | ---: | ---: | --- |
| 30 workers | English | 128 | 129 | 0 | None |
| 30 workers, Reduce Motion | Simplified Chinese | 127 | 128 | 0 | None |
| Waiting for input | English | 128 | 127 | 0 | None |
| Waiting for input | Simplified Chinese | 129 | 129 | 0 | None |

All eight `Dock transition` lines reported `gaps=0` and `focusEvents=[]` across **1,025 observations**. QA also inspected the light English and dark Simplified Chinese settings previews at 880 × 628. Both retained readable controls and the Finder button. No installed app, real session data, or user preferences were changed.

## 1.6.3 · Immediate Dock changes with Settings open

On December 23, 2026, QA independently ran `Scripts/qa.sh` against build 11, executable `8e01bf38`, from the renamed PocketHardhats directory. Strict signature verification passed and the script exited 0. **All 71 XCTest cases, 44 smoke assertions, and 200 window interaction assertions passed.** QA used synthetic data and separate processes without `--live`. The installed app and user preferences stayed untouched.

**Settings remained visible at every sample. Keyboard focus briefly changed on all eight switches.** The release applied the accessory activation policy while Settings was still open. All eight follow-up clicks reached the Finder test callback. The window returned to its normal level and hiding behavior. All four runs kept the status item usable after closing Settings.

The test requested an 8 ms sampling interval while switching off Dock visibility. A visibility gap (`gaps`) records a hidden app, an invisible or fully occluded window, or a frame change. A focus gap (`focusGaps`) records a sample with an inactive app or a window without key status. AppKit notifications tracked focus separately. Each row below lists the first and second switch-off in that order.

| Scenario | Language | Observations | gaps | focusGaps | longestKeyGapMs |
| --- | --- | ---: | ---: | ---: | ---: |
| 30 workers | English | 123 / 120 | 0 / 0 | 1 / 0 | 29 / 33 |
| 30 workers, Reduce Motion | Simplified Chinese | 121 / 123 | 0 / 0 | 0 / 0 | 17 / 26 |
| Waiting for input | English | 123 / 122 | 0 / 0 | 0 / 0 | 15 / 22 |
| Waiting for input | Simplified Chinese | 119 / 126 | 0 / 0 | 0 / 1 | 36 / 23 |

Across **977 samples**, QA recorded **0 visibility gaps** and **2 focus gaps**. Every `focusEvents` list contained one `NSWindowDidResignKeyNotification` and one `NSApplicationDidResignActiveNotification`, for 16 notifications in total. Key status returned in every case. The longest reported interval was **36 ms**, within the test's 50 ms limit. Notifications captured transient changes between samples. The measurements cannot rule out a visual artifact between samples.

For the directory rename, QA found the old absolute path in the previous SwiftPM test manifest, build description, source list, and module caches. After the old caches were backed up and new ones built, the same checks found no old path in `.build-qa/debug.yaml`, `description.json`, the test source list, or the Clang and test module caches.

## 1.6.4 · Local sessions and isolated previews

On December 23, 2026, QA independently ran `Scripts/qa.sh` against build 12, executable `1df53c5d`. Strict signature verification passed. The complete rerun exited 0 with **72 XCTest cases, 44 smoke assertions, and 188 interaction assertions passing**. Test instances used synthetic SQLite data and isolated preferences without `--live`.

- **Startup and isolation.** The retired `--demo` flag returned exit code 64 and a removal notice. A separate check combined it with a scoped `--probe` over a populated synthetic directory and received the same rejection without any session data. The interactive source selector and worker activity controls are gone. Only the screenshot exporter and smoke harness inject fixed samples.
- **Regression coverage.** Thirteen focused checks passed before the package run. A missing local index showed zero workers even with history visible. After creating the databases, refresh returned only records for the selected project. A WAL commit changed the local store while an injected sample stayed fixed across refreshes and language changes. Active and history filters worked in both paths. Five deterministic samples covered all ten activities, stable worker identities, the main session, and three named subagent roles.
- **Window interactions.** Four runs opened the packaged app directly on the local provider. Both languages covered a scrolling 30-worker project and a session waiting for structured input. The Chinese long-list run enabled Reduce Motion. Each run preserved the local source across history changes. The simulated reply cleared the waiting count.
- **Initial failure.** The first full run stopped at the open-popover check in the Simplified Chinese Reduce Motion smoke test. That exact test passed twice in isolation with 22 assertions each. The same executable then passed the complete suite. The original cause remains unconfirmed.
- **Dock behavior.** Eight off clicks yielded 977 observations, zero sampled visibility gaps, and one sampled focus gap. Seven clicks each produced one window resignation and one application deactivation notification. The longest measured loss of key status was 33 ms. All eight subsequent clicks reached the Finder test callback.
- **Visual review.** The release produced 11 PNGs and two GIFs per language. Each crew GIF measured 720 × 876 and each team GIF measured 720 × 796. All four contained 12 distinct frames and looped over two seconds. QA inspected the English overview, collapsed parent, Chinese dark team, and a local input fixture. Original session names remained visible, and the footer showed the history action and read-only status. Preview images use fixed examples and contain no real user data.

## 1.6.5 · Brand consistency and footer cleanup

On December 23, 2026, QA independently ran `Scripts/qa.sh` on build 15, executable `b9f0768a`. Strict signature verification passed and the script exited 0. **All 72 XCTest cases, 44 smoke assertions, and 188 interaction assertions passed.** The suite used synthetic databases and isolated preferences. It did not access real sessions, migrate user settings, or operate the installed app.

- **Brand.** The signed identifier and property list agree on `local.pockethardhats.companion`. The executable and Swift package use `PocketHardhats`. The English and Simplified Chinese name resources match the rendered popover and Settings titles. A search of the app bundle, source, scripts, tests, and developer documents found no previous brand spelling.
- **Footer.** QA inspected both languages, including pending input and the expanded team. The area formerly occupied by the read-only label was uniform across 18 popover PNGs, ten synthetic local screenshots, and 48 frames from four GIFs. The same region had visible contrast in the 1.6.4 previews. History, active-only filtering, the settings gear, and motion controls passed their interaction checks. The synthetic database checksums remained unchanged.
- **Defect handoff.** Build 13 lost focus on the first Dock hide in two full runs and one focused run. Build 14 passed that case, then lost focus after showing the Dock in the Chinese Reduce Motion scenario. A focused retry failed the duration check on hide. Build 15 added recovery for both directions and moved diagnostics ahead of the duration assertion. The 50 ms limit remained unchanged.
- **Final Dock observations.** Eight hide operations produced 979 observations with zero sampled visibility gaps and eight sampled focus gaps. Every hide generated one window key resignation and one application deactivation notification. The longest measured loss of key status was 48 ms. All eight subsequent clicks reached the Finder test callback. The result establishes recovery within the measured limit on this machine. Brief focus changes still occurred.
