# Local Codex activity · PARTIAL

Pocket Hardhats monitors local Codex SQLite metadata in read-only mode. Since version 1.2, it can flag some structured requests for user input. It cannot reliably identify plain-text questions, approval requests or test commands. Check Codex for the original request and final outcome.

## Open in Codex in 1.8.0

The [local chat link](https://learn.chatgpt.com/docs/reference/commands) uses only the canonical top-level thread UUID from the existing same-project family. The split history key, title and path never enter the URL. NSWorkspace sends the URL to a registered handler with the Codex bundle identifier. Launch acceptance does not confirm which window or chat rendered. The app never submits, resumes or interrupts a turn.

Only an accepted request can acknowledge Ready locally. A main row captures its current Ready turn. A child never records a local acknowledgement. A bounded list in UserDefaults stores the last 512 SHA-256 digests of thread and completed turn pairs. A fresh completion has a different digest. An older result can reappear after eviction if Codex still reports it unread. The provider and diagnostic probes keep reporting raw Codex evidence. The UI also respects independent changes to Codex receipts.

## Main conversations and subagents

A parent edge, an explicit subagent source or a nested agent path identifies a child. Its activity query skips structured question extraction and unread receipt checks. Heartbeat timestamps and validated turn boundaries still drive Running and Ended. This also applies to nested and detached workers. A failed or interrupted child is shown as Ended. Missing or stale evidence remains Unknown. Only a main conversation can set the question count, unread count, wait clock or attention priority. Codex may update its own receipts when a link opens.

## Turn clocks and unread results

The clock uses the latest selected turn in each thread. For a supported open turn the total is wall time since `started_at`, including any wait. A valid terminal timestamp freezes it at `completed_at - started_at`. The second clock uses the structured request timestamp in milliseconds. Missing or inconsistent evidence suppresses the associated clock. Unknown activity does not advance a guessed duration.

Ready requires a completed turn and a compatible `thread_read_receipts` row for the original thread. The last published turn must match the selected completion. The first unread marker must be that turn or a validated earlier completion in the same history. An interrupted or failed turn cannot raise this flag. The app never writes a receipt or treats opening the menu as reading a result.

Coverage includes recent threads, discovered active families and tracked transitions. On cold start, an unrelated unread result outside the most recent 30 can be missed. To tolerate history and receipt writes arriving separately, the provider rechecks up to 30 previously active completions for up to 30 seconds on its existing refresh schedule. No confirmation means no flag. UserDefaults stores the People or Animals setting for the whole app. It keeps each worker’s trade, human outfit, animal and helmet overrides under hashed thread identifiers, without names, project paths, question text or timestamps.

The lead ran the packaged executable against two temporary projects on a local Codex App Server with loopback-only model responses. Eight scoped probes confirmed both running, A ready with B running, both ready, then A read with B still ready. The isolated test client marked A read. The app only queried metadata. This validates the tested schema with synthetic turns and does not establish complete coverage of the desktop client.

## What we verified

On December 22, 2026, we scoped the queries to the original project directory on a Mac running macOS 26.6. The first investigation used Codex CLI 0.179.0 and the second used 0.180.0-alpha.5. We found the main thread, three subagents for design, engineering and QA, and three parent-child relationships. A Swift probe observed all four workers running, then three running and one finished. It also captured evidence of recently completed reasoning. The app excluded internal automatic review threads.

During the second investigation, all 169 `reasoning` entries and 17 `agentMessage` entries in the project already had end times. A further 450 samples at intervals of about 100 ms picked up 17 distinct `reasoning` entries as the latest item, all of them already complete. We could not verify reliable detection of reasoning or writing **in progress**. Through 1.6.5 the app briefly labeled recently completed activity in the past tense. In 1.7.0 recent phases remain diagnostics only.

The project also contained `webSearch`, `fileChange` and `commandExecution` items. A tool type, a pause, an approval setting or an `open` parent-child relationship cannot establish that the user needs to respond. Early inspection found no dedicated column for a pending user request. Version 1.2 added the structured question check described below.

The [Codex App Server documentation](https://developers.openai.com/codex/app-server/) describes the lifecycle of sessions, turns, tool events and requests. We found no verified way to passively subscribe to user requests in the running desktop instance. Pocket Hardhats starts no additional service, connects to no private IPC endpoint and installs no hooks. The local SQLite filenames and columns are implementation details. A different version or storage mode could make the integration unavailable.

## Project identity in 1.8.1

Each read resolves project metadata from the same local state database as the thread index. A nonempty `threads.project_id` takes precedence. Without one, the working directory must match exactly one distinct `project_roots.project_id` by absolute path, ignoring trailing slashes. The app does not infer ownership from a parent directory, session title or folder name.

A valid project ID and nonblank `projects.name` give the section its identity and display label. The ID connects multiple registered roots and remains stable across renames. A shared directory without an explicit ID, an unknown ID or missing metadata falls back to grouping by full working directory. The app never rewrites Codex history after a folder move. A scoped `--project` probe still selects only that exact directory.

Hover text lists the distinct working directories of visible members. Matching project names stay separate with folder hints. Parent and child rows may span roots only when their resolved project identity agrees.

## Session selection and relationships

- The default data directory is `~/.codex`. The app uses the launch process’s `CODEX_HOME` when it is an absolute path. Directory aliases are supported. The database files themselves must be regular files without symbolic links.
- The app selects `threads` from `state_5.sqlite`. When a directory is specified, it filters by exact `cwd` before applying the limit. It excludes archived records, empty paths, empty IDs and internal reviews with `thread_source = guardian_review`. Display names use `name`, then `agent_nickname`, then the last six characters of the thread ID. Names and paths can reveal personal information. Close the popover before sharing your screen.
- The provider includes the 30 most recently modified threads and checks for other active sessions. On the first read and the next sample at least 60 seconds after each full check, it looks up the latest turn by index for each in-scope thread ID. Intervening samples check the latest 30, sessions modified in the last ten minutes and previously active IDs. The discovery cache tracks active and previously observed unread IDs plus short-lived receipt retry deadlines in memory and checks both scope and status before reuse. If activity changes without a corresponding modification time update, a newly active session outside the top 30 may only appear at the next full check.
- `thread_spawn_edges.parent_thread_id` and `child_thread_id` identify relationships within a project. The app also reads `agent_path` when available. For active and detected unread sessions it follows links in both directions to include eligible parent threads, finished subagents and other members. It avoids revisiting records and skips missing, archived, cross-project and internal review threads. Without a relationship table it leaves threads unlinked.
- In `thread_history_1.sqlite`, the provider selects the highest ordinal in `thread_turns` for each thread. Only for an ongoing turn does it fetch the highest-ordinal `thread_items` entry in that turn. It also checks open turns for structured questions after the latest user message. The observed database has indexes by thread and turn, so these queries can avoid a full item scan.

## Evidence and displayed activity

This table describes main conversations. Subagents use the [simplified status rules](#main-conversations-and-subagents).

| Latest valid evidence | Status or hint |
| --- | --- |
| `completed` with valid timestamps and a matching unread receipt | Ready. It contributes to the unread count only. |
| Other valid `completed` or `interrupted` turns | Ended. The app makes no assumption about success. |
| `failed` with a valid end time | Error |
| Open turn with a pending structured question and activity in the past 24 hours | Needs input, ahead of other activities |
| `inProgress` with no end time and fresh activity | Running |
| Latest item in that turn is an unfinished `webSearch` or `fileChange` with a valid start | Researching or Building |
| Latest item in that turn is an unfinished `reasoning` or `agentMessage` that began in the last 15 seconds | Thinking or Writing |
| Same item types with valid start and end times, completed in the last 15 seconds | Running with a diagnostic hint excluded from the popover |
| Running evidence older than ten minutes, conflicting or missing turn times, or an unrecognized status | Unknown, subject to the 24-hour question rule above |

The [menu priority](STATUS_MOTION.md) is Needs Input, then Ready, then Running across all projects. A question can suppress the unread count in the menu while the result remains visible in the expanded list.

The ten-minute activity window uses the turn’s start and the latest item’s creation, start and end times. Specific activities must belong to that turn. Searches and file changes must also have started within ten minutes. Long-running sessions without events may temporarily appear as Unknown, and an abnormal exit may leave a session looking active until the window expires. Renaming a session does not reset the window. Short actions may finish between samples. We tested unfinished reasoning, writing, search, file changes and interrupted turns with synthetic records. We did not observe those specific branches live in this project.

## Read-only access and failure handling

- Connections use SQLite read-only and query-only modes, with temporary tables in memory. The index and activity databases each have a separate read transaction, so their updates can be briefly out of sync. SQLite parses the structure of relevant agent messages in `item_json` locally. The app receives only the matching timestamp from that check. It does not retrieve the JSON body, question text, options, answers, command arguments, output or error details. It does not save session snapshots or transmit data.
- Following the [SQLite WAL locking protocol](https://www.sqlite.org/walformat.html), the provider briefly holds a read lock on the main database’s shared-lock range. This prevents normal changes of journal mode or removal of the WAL files during inspection. Apple’s XNU 10002 series [header](https://github.com/apple-oss-distributions/xnu/blob/xnu-10002.1.13/bsd/sys/fcntl.h) and [kernel code](https://github.com/apple-oss-distributions/xnu/blob/xnu-10002.1.13/bsd/kern/kern_descrip.c) document and implement `F_OFD_SETLK`. We compiled for a macOS 14 deployment target and ran the provider on macOS 26.6. We did not retest on a Mac running macOS 14.
- When both `-wal` and `-shm` are present, SQLite coordinates reads of committed data. If only one exists, the provider refuses the read and creates no replacement. Lock contention or a transition in progress returns a busy status so the app can retry.
- With both sidecars absent, the provider checks page size, page count and version counters in the [SQLite file header](https://www.sqlite.org/fileformat2.html) against the actual file length. It uses read-only `immutable=1` only for a main database consistent with a standalone snapshot. This avoids creating sidecars. It checks file identity, size, modification and metadata-change times, and sidecars before and after reading. Changes invalidate the sample. These checks cannot recover an externally deleted journal containing uncommitted or uncheckpointed changes.
- An unavailable index produces an unavailable status. If activity history is missing or incompatible, the app lists the sessions it can read and marks their activity Unknown. Offline fixtures never fill gaps in a live sample.

## Engineering probes

An optimized build read a synthetic database of 5,000 sessions and 5,000 turns on the Mac described above. One running worker and its finished parent were outside the latest 30. The first read took 8.27 ms. The next 20 averaged 0.34 ms. Every read returned 32 workers. The directory contained only the two checkpointed main databases both before and after the run. The file cache was warm, and timings on other machines may vary.

A second test simulated concurrent writes with 40,000 synthetic records. About 30 ms after the probe launched, a writer opened the index and committed a change. The provider discarded the first sample as busy. All 20 subsequent samples succeeded.

## 1.1 live verification

Pocket Hardhats watches the Codex directory and both databases’ WAL files through macOS file system events. Directory changes reveal newly created or replaced sidecars. A read is scheduled about 350 ms after the first notification in a batch. If a read is already in progress, notifications coalesce into one pending refresh. A fallback timer runs every 3 seconds with the popover open and every 10 seconds when closed. The app has a single local source. Offline previews never initialize this watcher. These intervals describe scheduling. End-to-end delay from the start of an action to its appearance in the app can vary.

On the test machine, `codex app-server daemon version` reported that the default control socket was absent. The [official App Server protocol](https://developers.openai.com/codex/app-server/) exposes loaded thread status, turn starts and ends, output deltas and some reasoning events on the corresponding service connection. We found no verified read-only subscription for a third-party app to the current desktop instance. Starting a separate service would not demonstrate access to that instance’s work. We did not connect to a private desktop socket, resume user threads, enable remote control or read a message stream.

Between 22:02 and 22:08 on December 22, 2026, the lead agent took 2,200 samples from the four project threads with a 150 ms pause between samples. It compared only the latest item’s type, ordinal and start and end times. All 112 distinct reasoning records and 5 message records already had end times at first observation. Brief events can fall between samples. These observations cannot establish when other versions write their records. Live checks verified Running and Ended states and recent activity hints. Unfinished reasoning and writing were tested only with synthetic data.

When the design agent resumed work, watch mode recorded the following changes through the same store used for file events and fallback polling. Diagnostics printed counts only. The app keeps no copy of this history.

| Local time | Sessions | Workers | Running | Ended |
| --- | ---: | ---: | ---: | ---: |
| 22:06:24 | 1 | 4 | 3 | 1 |
| 22:06:44 | 1 | 4 | 4 | 0 |
| 22:06:57 | 1 | 4 | 3 | 1 |

At 22:06:48 the same run recorded a recent output hint for one worker. The message content played no part in that decision.

## 1.1.1 cross-project fix

Normal startup covers all projects. Investigation found that the indexed thread ID sometimes pointed to an older history. Some `rollout_path` values ended in `<thread UUID>_<history UUID>.jsonl`. The local metadata contained 39 such records, with turns under both keys. The previous version queried only the thread ID, so it displayed an active session in another directory as Ended.

The provider now checks only the identifier suffix in the index and also supports `.jsonl.zst`. Matching never opens the session file or reads messages. It accepts the thread’s own UUID followed by a second valid UUID only if the second identifier does not belong to another indexed thread. The original thread ID still determines the project, name, relationships and worker appearance. The provider compares the start times of the latest turns in the two histories because ordinals are local to each history. If the new history key has no turn yet, the app shows Unknown. The recent list, checks for older active sessions, cache validation and related thread lookups all use this logic.

This matching rule comes from local observations. Codex storage can change. The empty state reports only what the current sample detected. Run the following command from the project root for aggregate counts across projects. It prints no names, paths, identifiers or conversation content.

```sh
"dist/Pocket Hardhats.app/Contents/MacOS/PocketHardhats" --probe-all
```

## 1.2 structured questions

The types generated by Codex CLI 0.180.0-alpha.5 include `delivery` and `questions` fields on `agentMessage`. We observed an asynchronous multiple-choice question and a user reply in the same turn. For an ongoing turn, the app checks only `agentMessage` items after the most recent `userMessage`. SQLite checks valid JSON for `delivery` equal to `async`, a nonempty `questions` array and a text-valued `title` on the first element. It returns only the matching creation time. Missing columns or an unmatched structure produce no alert. Tool calls do not clear the alert. Waiting workers keep their sessions active and count separately from running workers.

The next user message in the same turn clears all earlier question markers. This rule cannot match individual answers, so an unrelated follow-up may clear the alert too early. If the reply record is missing, later activity can extend the reminder. The reminder stops when the turn ends, a new turn begins or the latest activity is over 24 hours old. Plain-text questions, operation approvals and requests absent from the database are outside this rule.

We replayed 6 events from a question about installation. We extracted only in-scope types, times, ordinals and structural flags, replaced identities and used a placeholder question to reconstruct the open turn in a temporary database. The installed build’s probe reported 1 waiting when asked, 1 while work continued and 0 after the reply. We did not measure the live delay from question to alert. Coverage remains **PARTIAL**.

In a later live check, the user confirmed that the structured question appeared in both the menu bar and popover. The installed app’s watcher automatically changed from 1 waiting to 0 after the reply. That verification covers one asynchronous multiple-choice question.

## 1.4 subagent roles

The main label uses `name` in the local Codex index, then `agent_nickname`, then a placeholder containing a short ID. Records with a parent link, a nested agent path or an explicit subagent source can display a role. The app checks for a recognized `agent_role` first and then tries the final component of `agent_path`. An unrecognized role appears as Subagent. Names, conversation content and activities are never used to infer a job. The provider reads the existing projects and relationships without modifying them.

## 1.6.5 · When the menu shows Running

The main label reports the latest supported state of a turn. It cannot establish when a model starts reasoning or streaming text from an already completed record. Thinking and Writing require an open reasoning or agent-message item started within 15 seconds. A just-completed item may produce a short past-tense subtitle while the label remains Running. A subsequent tool item replaces that evidence. The app does not classify an arbitrary command as a particular task.

A 120-second read-only observation followed one active project turn in the local history database. The sampler requested the four latest reasoning and agent-message records in the turn about every 50 ms, using only ordering, type and timestamp fields. Across 2,235 successful queries with no errors, it saw 10 distinct reasoning records and two agent-message records. Every one already had a completion timestamp on first observation. Median recorded durations were 503 ms and 1,629 ms respectively. These are item durations, not latency measurements.

This sample is consistent with completed records becoming visible in batches. It cannot establish whether the database ever contained a shorter open interval between reads, nor does it characterize other Codex versions. Increasing the UI polling rate alone cannot reconstruct a missing start signal. The app continues to report Running when it has turn evidence but no supported live phase.
