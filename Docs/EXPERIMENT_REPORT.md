# Pocket Hardhats collaboration experiment

The experiment tested whether three Codex subagents could build compatible parts of a native app in parallel and independently check the result. The lead made product decisions and integrated the work. The evidence consists of Swift types, builds, renders, tests and defect reproductions. There was no single-agent control group, so the experiment cannot establish time or cost savings.

## Design and handoffs

The original layout drew on a user-provided animation. A left-aligned, 360 pt column used system fonts and PingFang, with a 17 pt header, 14 pt session names and 12 pt supporting text. The palette combined warm white (#F8F8F4), navy (#262931), green (#087768), apricot (#FFEED4) and amber (#994100). Only rows waiting for a response received a full highlight. Thin lines separate projects.

    Hardhat  App name                     Waiting count
    Chevron  Project                       Worker count
             Worker  Session title         Activity
                     Short description
    Source                     Scene  Pause  Quit

Three real subagents shared the lead's project directory. Names in the original log identify the agents used for that run.

| Owner | Scope | Handoff |
| --- | --- | --- |
| Lead | Product, model, UI, app entry point, packaging | Swift interfaces, native popover, a runnable build, preview and interaction commands |
| Designer · Dewey | Art, ArtPreview, art notes | Pixel drawing code, an 18 pt template, seven original actions, transparency checks, two render reviews |
| Engineer · McClintock | Local provider and integration notes | Read-only activity, evidence boundaries, fallback behavior and project-scoped probes |
| QA · Planck | Tests, QA script and results | Synthetic databases, independent assertions, defect reports and packaged app regression |

Design delivered a neutral worker and layout before animation. Engineering and QA agreed on synthetic SQLite schemas and exercised the core before the app entry point was ready. The lead returned actual SwiftUI renders for visual review and handed the signed build to QA. Follow-ups reused the same agents.

## Initial findings

1. A turn can be active without identifying the specific task. Engineering separated running evidence from activity. Elapsed time alone never signaled a request for input.
2. QA found that macOS directory aliases blocked access. Engineering resolved the root directory while still rejecting database file symlinks. QA checked both.
3. Design improved the dark outline and menu hardhat. QA found the timer skipped blinks. The lead switched to sequential frames. A 30-worker project exercised layout limits.
4. Window-level clicks showed a close assertion racing the system animation. Bounded waits replaced that assumption. QA tested both motion preferences.
5. Automatic review threads appeared in the crew. Engineering excluded them by explicit source and QA tested schemas both with and without that column.

A clean arm64 build passed plist and local signature checks. Launch Services opened the app and 11 scoped interactions passed. The team reviewed 96 color combinations, seven 12-frame actions, six stills and two loops. Independent results were 20 XCTest cases, 20 smoke assertions and 26 interaction assertions across two motion preferences. These categories count different things and should not be added as separate test cases.

Live coverage was **PARTIAL**. Separate snapshots of four project threads showed 4, 3, 2 and 1 running with 0, 1, 2 and 3 resting. The snapshots do not measure notification latency. Live search, edits, approvals, questions and testing were unconfirmed in the first build. Validation used scoped metadata and synthetic data. It did not modify global settings, install hooks or publish content. The lead wrote the in-app smoke harness and QA independently developed and ran regression tests. Mouse events stayed within app windows. Other OS versions, multi-day resource use and notarized distribution were not tested.

## 1.1 · Reading a closed database

User feedback exposed an assumption that both SQLite sidecar files would always exist. Early tests had treated refusal to read missing sidecars as a safety feature. QA ran the old and new providers on identical checkpointed databases. The new version read a finished worker without creating sidecars. Additional tests covered cold starts, one missing sidecar, invalid headers and concurrent writes.

A second design review doubled as a live check. The same session with four members changed from three running to four and back to three. Completed reasoning and message items were observable. Sustained live phase detection remained partial. A fresh build passed 33 XCTest cases, 20 smoke assertions and 36 interaction assertions. The lead's 16 project-scoped checks partly overlapped. Nine PNG files matched the reviewed images byte for byte.

## 1.1.1 · Cross-project regression

The user identified an older session with multiple history identifiers. During one turn, the old reader showed 22 ended sessions, while the fix showed one running and 21 ended. The global count later reflected completion. The lead verified the fix and retained two-project fixtures with split identifiers, a larger stale ordinal and cleanup after completion. Independent QA for the previous build covered 1.1.0.

## 1.2 · Installation and questions

The user authorized a personal installation outside the project. The lead checked the disk image, Spotlight, quit, relaunch and repeated open. A live observation missed the first request. A replay without message text showed waiting counts of 1, 1 and 0 at the question, later work and reply.

The lead ran 41 XCTest cases and 76 script assertions. Design reviewed three images, engineering examined evidence boundaries and QA ran six independent probes plus an image mount check. These checks overlap. Plain questions and approvals remained unsupported. An unrelated reply in the same turn can clear a request, and continued activity can extend it. A newer alias without a turn falls back to Unknown. The build was locally signed and the image was not notarized.

On 2026-12-22 at 22:41, the user confirmed a structured request in both menu and popover. Running counts went from 1 to 0 to 1 and waiting counts from 0 to 1 to 0. A separate read after the reply found zero waiting. The 17 seconds between changes included human response time. Exact visual dismissal latency was not measured.

## 1.3 · Language and design options

Engineering and QA agreed on language identifiers, isolated preferences and preview commands. Design provided icons and poses for the lead's offline comparison. Four workers ran concurrently in the project. The known agent paths identified these roles, but no universal populated role field was found.

An offscreen SwiftUI menu rendered a placeholder. A gear button and native menu made the language control visible. Timing isolation kept synthetic clicks independent of normal popover dismissal. WebKit checked 96 combinations for switching, row counts, waiting markers and overflow. Only the default page received visual inspection. English became the default, with optional Simplified Chinese and unchanged live titles.

QA reproduced a missed click between the icon and label in the Chinese footer. Engineering extended three buttons' hit areas. The lead reran 17 Chinese interactions and retained the failure coordinate. Independent results were 50 XCTest cases, 28 smoke assertions and 68 interaction assertions. Preference restoration used isolated instances. The personal installation was backed up, updated and launch-tested.

## 1.4 · Pocket Hardhats

The user chose the bilingual brand and retained the icon, workers, original session titles and project hierarchy. Only subagents gained role labels. The lead updated naming and packaging, engineering tested role sources, design reviewed eight bilingual renders and QA verified synthetic records and the build. The two-line active count included the parent. Bundle preferences, drawing code and icon were preserved. Independent results were 54 XCTest cases, 32 smoke assertions and 68 interaction assertions. The lead checked the disk image, backup, running mode and Spotlight. The executable digest began with 471b7585.

## 1.5 · Separate Settings and motion study

The lead built a reusable Settings window. Engineering isolated the login service behind a test double. Design reviewed bilingual output and QA exercised the controls. The window initially lacked an offscreen size, so layout was derived from content. QA found language-dependent wrapping and added height checks for warnings. Results were 60 XCTest cases, 42 smoke assertions and 100 interaction assertions.

The test process successfully switched Dock modes. The login service returned notFound in both build and personal directories. No login item was registered. The 96-frame, 16-second study compared four workers with staggered changes every four seconds. All remained Running. The rotation never shipped.

## 1.6.0 · Appearance and installation location

The user kept the personal installation and its enabled Dock preference. Show in Finder was added. The Finder reveal request succeeded without inspecting Finder contents. System appearance became the default, with per-app light and dark overrides. QA tested both languages in isolation. Results were 67 XCTest cases, 44 smoke assertions and 132 interaction assertions. System-wide appearance was left untouched. The disk image mounted and the personal installation launched. Live coverage remained partial.

Design compared fixed tasks and fixed tools in two eight-second studies. Counts of changed pixels across successive frames were 38,208 and 19,232. No human attention measurements were made. Both remained [offline proposals](RUNNING_RESEARCH.md).

## 1.6.1 · Recovering Settings

The user reported that turning off Show in Dock made Settings disappear. QA spotted a test helper that brought the window forward before every click. With that helper removed, the previous version reported a visible window while the app and window had lost focus. Engineering added bounded recovery for an open window and canceled it on close or minimize.

QA passed 67 XCTest cases, 44 smoke assertions and 164 interaction assertions. Four scenarios included eight Dock cycles, 24 foreground checks and eight follow-up clicks. ServiceManagement and login registration were removed. No logout or restart was performed. The app leaves separately configured system login items alone.

The designer verified eight evidence-based states, an Unknown fallback and a demo-only Testing pose. The user chose a direct mapping from status to action. The local database can expose reasoning or writing only after completion, so reliable live recognition of every phase remains unverified.

## 1.6.2 · Preventing transient focus loss

The user still saw a flash. The lead added focus notifications and repeated samples during each switch. An isolated copy of 1.6.1 missed three of 125 samples and emitted both window and app deactivation events. Engineering removed timed reactivation and deferred the policy change until Settings closes. Turning the switch back on cancels it. The lead observed zero gaps and no focus loss events in 127 and 129 samples on the new build. This measures AppKit state, not every physical display frame.

See [QA](QA.md), [integration](INTEGRATION.md), [art](ART.md), [installation](INSTALL.md) and the [project report](PROJECT_REPORT.md).

The independent 1.6.2 run passed 71 XCTest cases, 44 smoke assertions and 168 interaction assertions. Eight switch-off checks produced 1,025 samples with zero gaps and no focus loss notifications. Four close checks confirmed that the Dock policy changed after the window closed. Documentation now has parallel English and Simplified Chinese user guides, English engineering records and a local-only chronological agent log.

## 1.6.3 · Immediate Dock behavior and checkout rename

The user reported that the 1.6.2 workaround kept a visible Dock icon until Settings closed. Engineering checked public activation and panel behavior. The lead compared ordinary windows and nonactivating panels in a local test app. Both could lose focus on a policy change. The selected implementation keeps one app process, changes the policy on click and temporarily protects the existing window's order. A one-shot activation observer replaces repeated delayed attempts. The app restores ordinary window behavior after the transition. Closing and minimizing cancel the protection.

QA now separates visibility gaps from key-window notifications and records the duration of any loss of focus. A short resignation event is possible even when the window stays visible. The harness checks for key recovery within 50 ms as well as normal window level, an updated Dock policy and the next click before close. It does not measure pixels on the physical display.

The project moved to PocketHardhats. QA identified stale absolute paths in generated SwiftPM metadata. The lead backed up the old caches before a clean build. Design rendered both README files locally in WebKit and tested the links in each direction. The previews use simulated application data. No remote branch was created.

On build 11, independent QA passed 71 XCTest cases, 44 smoke assertions and 200 interaction assertions. All eight immediate Dock removals preserved the window in 977 sampled observations. AppKit reported key resignation on each transition. Two samples caught temporary loss of focus and the longest measured interruption was 36 ms. No screen recording was used. These results do not rule out a brief visual change in the title bar.

## 1.6.4 · Separating documentation from the running app

The user found the source switch confusing. Both normal configurations now open a single local view, including when no compatible records exist. No activity can be assigned by clicking a worker. The view still supports collapse, history, animation pause, settings and quit. Neither the app nor the documentation automatically substitutes synthetic sessions for unavailable local data.

The designer used fixed records for two localized animations of the same parent and three subagents. Each GIF has twelve distinct frames, rendered by the app's view and drawing code. The README labels these fictional examples outside the image. Offline exports never start the local watcher. A legacy invocation that previously promised synthetic data now fails before opening the app, so it cannot accidentally expose real titles.

QA replaced interactive sample tests with local-source checks and isolated rendering tests. A Chinese reduced-motion smoke run initially missed the open popover. Two isolated retries passed. This was not sufficient to identify a cause.

The complete rerun on the unchanged release binary passed 72 unit tests, 44 smoke assertions and 188 interaction assertions. The first smoke failure remains documented in the [QA report](QA.md). The independent run also confirmed that the old launch argument exits before querying a project.

## 1.6.5 · What Running can tell us

The user asked why the workers rarely changed from Running. Engineering checked the phase rules while the lead sampled timestamps and item types for a single project turn. All ten reasoning items and both agent messages were complete at first observation, even with 2,235 reads over two minutes. These readings support the decision to keep live phase labels tied to open items. The [integration notes](INTEGRATION.md) describe the limits of the sample.

The lead aligned the Swift package, test module, bundle identifier and defaults keys. Design checked both animated readmes and found two older fixture images outside the readmes. The lead replaced both. Removing the footer label did not change data access.

Independent QA found that Settings could remain visible but lose keyboard focus during a Dock switch. The first change deferred activation until after AppKit finished its callback. The second applied the protection to both directions and added one bounded focus check after 17 ms. QA retained the same focus and visibility thresholds. See the [QA report](QA.md) for the release results.

Build 15 passed 72 unit tests, 44 smoke assertions and 188 interaction assertions. Across eight Dock hides, QA observed zero visibility gaps in 979 samples. The longest measured keyboard focus gap was 48 ms. The lead compared the disk image and installed executable with the tested build and verified one running instance. Existing preferences were carried over by a one-time local installation step. Manual upgrades from older previews may require setting preferences again.

## 1.7.0 · Stable trades, live totals and confirmed unread results

The user chose automatic trades with optional manual changes, full-turn wall time and local commits on main. The same designer, engineer and QA agents worked in parallel. The lead owned the Swift interfaces, assignment logic, right-click menu, timers, bilingual views, release build and review of each handoff. No manual intervention was required during this iteration. No installation, publication or remote branch update was performed.

- Design delivered six 48-frame work cycles, gestures, a ready flag, a menu icon, an offline renderer and three art tests. Independent review of both languages led to a shorter Chinese receipt caption and an explicit denominator in the English active count.
- Engineering supplied time evidence and optional receipt checks. QA reproduced a missing family with a 32-thread fixture. Engineering extended discovery to cover unread children and added a bounded retry for late receipts. The lead verified two concurrent projects and independent receipt clearing in an isolated server with a local response simulator. Live coverage remains **PARTIAL**.
- QA added preference, priority, layout and packaged database checks. A debug run reached the native worker menu but failed the Finder assertion because the executable was outside an app bundle. The packaged tests exercised the actual Finder target. Visual review also caught a native menu placeholder obscuring a row in an offscreen fixture. The lead restricted the overlay to hosted windows. QA added a pixel regression and reran the full suite.

The clean build produced version 1.7.0 (16). [Independent QA](QA_V2.md) passed 100 XCTest cases, 44 smoke assertions and 208 interaction assertions. Eight Dock hides had zero sampled visibility interruptions. Keyboard focus briefly changed for up to 33 ms. Read-only mounting of the verified disk image confirmed an identical executable to the tested bundle (SHA-256 `35416e8103ddb9637f7204c2948b029421c0ec415da3dc8aec241d7eab2ac2ef`). The disk image is local and ad hoc signed at the app level. There is no Developer ID notarization.

## 1.7.1 · Shuffle, installation and documentation

The user requested one Shuffle action for the whole worker and retained the menu priority of questions, unread results and running work. The lead reproduced a Settings visibility issue twice during regression and applied the focused panel fix. The [build 17 report](QA_V2.md#build-17-regression) records the verification.

At the user’s request, the lead backed up the personal 1.6.5 installation, quit the running 1.7.0 project build and started 1.7.1 from the personal Applications folder. A different cast was chosen for the bilingual README animations. Only the offline sample names changed. The [updated examples](ART.md) use fictional records and preserve the tested app’s priority rule. No release was published in this step.

## Open in Codex · Local build 19

The user chose row navigation without a link icon, a separate full-height disclosure control, main conversation routing for subagents and click-specific Ready acknowledgement. The lead implemented this iteration and ran the tests. No new delegation or independent QA run took place. An initial Settings focus failure led to an explicit application reopen check. The clean rerun passed 113 XCTest cases and 292 packaged assertions. The separate live check covered one main thread and three child routes. See [the regression report](QA_V2.md#local-build-19-regression) for limits.

## Main conversation reminders · Local build 20

The three original agents ran separate build 19 tests while the user checked navigation. Designer ran 8 tests, Engineer ran 18 each in Debug and Release, and QA ran 113 plus a 25-test subset. Completion times were deliberately staggered for observation. No unread receipts appeared for those three completed children. The user chose main-only reminders. The lead changed the provider, interface, navigation and samples, then ran the [build 20 regression](QA_V2.md#local-build-20-regression). Independent review of build 20 followed in the next session.

## 2026-12-25 · Build 20 live navigation follow-up

The lead resumed the three original agents with staggered observation windows. Designer passed 12 selected tests plus one state check and inspected the bilingual previews. Engineer passed 33 tests in each of Debug and Release. QA independently passed all 114 Debug tests, repeated eight focused tests and checked five additional synthetic scenarios. These runs overlap. QA recommended permanent coverage for children identified only by source or path.

With three real children working, the user confirmed that the main conversation showed the question sign, both row types returned to the same conversation and child rows looked correct. The scoped metadata check saw the main turn change from waiting to running after the reply and all three children finish. This exercise did not test an unread main result or cold launch. The [changelog](CHANGELOG.md) now records local builds separately from public releases.

## Animal characters · 1.9.0

The user selected the continuous motion of version B after comparing workwear, natural coats, simplified tools and a slower loop. The lead ported the selected artwork to Swift, separated species from the current trade and added regression tests. This iteration used a single agent. See [the local QA record](QA_V2.md#animal-characters-in-190-local-build-23) for frame comparisons and scope.

The user kept the hardhats and requested steady eyes and mouths. Build 24 removed blinking, including the rabbit’s extra blink. After reviewing the resting pose, the user requested open eyes there too. Build 25 changed four eye pixels in each of 96 resting renders. The user accepted this build for release. See [release verification](QA_V2.md#release-verification-for-190).
