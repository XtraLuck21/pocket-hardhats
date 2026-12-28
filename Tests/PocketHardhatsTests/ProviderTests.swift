import SQLite3
import SwiftUI
import XCTest
@testable import PocketHardhats

/// Only synthetic records. No user home resolution or conversation fixture files.
final class ProviderTests: XCTestCase {
    private let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent(".build-qa/合成 #?& 测试-\(UUID())")
    private let now = Int(Date().timeIntervalSince1970)
    private var state: URL { root.appendingPathComponent("state_5.sqlite") }
    private var history: URL { root.appendingPathComponent("thread_history_1.sqlite") }
    private func read(_ project: String? = nil) -> Snapshot {
        LocalProvider(home: root, project: project).read()
    }

    override func setUpWithError() throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: root)
    }

    private func execute(_ file: URL, _ sql: String) throws {
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        guard sqlite3_open(file.path, &db) == SQLITE_OK,
              sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK else {
            throw NSError(domain: "fixture", code: Int(sqlite3_errcode(db)),
                          userInfo: [NSLocalizedDescriptionKey: String(cString: sqlite3_errmsg(db))])
        }
    }

    private func makeThreads() throws {
        try execute(state, """
            CREATE TABLE threads(id TEXT PRIMARY KEY,cwd TEXT,name TEXT,agent_nickname TEXT,
                updated_at INTEGER, archived INTEGER, title TEXT DEFAULT 'SECRET',
                first_user_message TEXT DEFAULT 'SECRET', preview TEXT DEFAULT 'SECRET');
            INSERT INTO threads(id,cwd,name,agent_nickname,updated_at,archived) VALUES
                ('alpha','/a/app','界面',NULL,\(now),0),
                ('beta','/a/app',NULL,'画工',\(now),0),
                ('gamma','/b/app',NULL,NULL,\(now),0),
                ('archived','/a/app','SECRET',NULL,\(now),1);
            """)
    }

    private func makeHistory(_ records: String) throws {
        try execute(history, """
            CREATE TABLE thread_turns(thread_id TEXT,turn_id TEXT,rollout_ordinal INTEGER,
                status TEXT,started_at INTEGER,completed_at INTEGER);
            CREATE TABLE thread_items(thread_id TEXT,turn_id TEXT,rollout_ordinal INTEGER,
                item_type TEXT,created_at_ms INTEGER,started_at_ms INTEGER,completed_at_ms INTEGER);
            \(records)
            """)
    }


    private func makeProjectRoots() throws {
        try makeThreads()
        try execute(state, """
            CREATE TABLE projects(id TEXT PRIMARY KEY, name TEXT);
            CREATE TABLE project_roots(project_id TEXT, path TEXT);
            INSERT INTO projects VALUES ('one','Moon Studio'), ('two','Moon Studio');
            INSERT INTO project_roots VALUES ('one','/a/app/'), ('one','/b/app'), ('one','/b/app');
            """)
    }

    @MainActor
    func testProjectNameAndCollapseFollowIdentityAcrossRootsAndRenames() async throws {
        try makeProjectRoots()
        try makeHistory("")
        let snapshot = read()
        XCTAssertEqual(snapshot.groups.count, 1)
        let group = try XCTUnwrap(snapshot.groups.first)
        XCTAssertEqual(group.title, "Moon Studio")
        XCTAssertEqual(group.title(in: .simplifiedChinese), "Moon Studio")
        XCTAssertEqual(group.directories, ["/a/app", "/b/app"])
        XCTAssertEqual(group.workers.count, 3)
        XCTAssertEqual(group.workers.first { $0.id == "alpha" }?.name, "界面")
        let store = CrewStore(project: nil, defaults: nil, initialSnapshot: snapshot)
        store.toggle(group.id)
        try execute(state, "UPDATE projects SET name='Personal' WHERE id='one'")
        store.setSnapshot(read())
        XCTAssertEqual(store.snapshot.groups.first?.title, "Personal")
        XCTAssertEqual(store.snapshot.groups.first?.id, group.id)
        XCTAssertTrue(store.collapsed.contains(group.id))
        XCTAssertEqual(read("/b/app").workers.map(\.id), ["gamma"])
    }

    func testProjectIDsOverrideAmbiguousRootsWithoutMergingNames() throws {
        try makeProjectRoots()
        try makeHistory("")
        try execute(state, """
            ALTER TABLE threads ADD COLUMN project_id TEXT;
            INSERT INTO project_roots VALUES ('two','/a/app');
            UPDATE threads SET project_id='one' WHERE id='alpha';
            UPDATE threads SET project_id='two' WHERE id='beta';
            UPDATE threads SET cwd='/a/app' WHERE id='gamma';
            """)
        let groups = read().groups
        XCTAssertEqual(groups.count, 3)
        XCTAssertEqual(groups.first { $0.id == "/a/app" }?.workers.first?.id, "gamma")
        let named = groups.filter { $0.title == "Moon Studio" }
        XCTAssertEqual(named.count, 2)
        XCTAssertEqual(Set(named.map { $0.header(in: .english, among: groups) }).count, 2)
        try execute(state, "UPDATE threads SET cwd='/b/app' WHERE id='beta'")
        XCTAssertEqual(read().workers.first { $0.id == "beta" }?.codexProject?.id, "two")
    }

    func testProjectFallbackForMissingMetadataAndUnregisteredSubfolders() throws {
        try makeProjectRoots()
        try makeHistory("")
        try execute(state, """
            ALTER TABLE threads ADD COLUMN project_id TEXT;
            UPDATE threads SET project_id='unknown' WHERE id='alpha';
            UPDATE threads SET cwd='/a/app/subdir' WHERE id='beta';
            UPDATE threads SET project_id='one' WHERE id='gamma';
            ALTER TABLE project_roots RENAME COLUMN path TO unavailable;
            """)
        XCTAssertEqual(Set(read().groups.map(\.title)), ["Moon Studio","app","subdir"])
        try execute(state, "ALTER TABLE project_roots RENAME COLUMN unavailable TO path")
        XCTAssertEqual(Set(read().groups.map(\.title)), ["Moon Studio","app","subdir"])
        try execute(state, "UPDATE projects SET name='  '")
        XCTAssertEqual(Set(read().groups.map(\.id)), ["/a/app","/b/app","/a/app/subdir"])
    }

    func testProjectRetainsOlderChildAcrossRootsOnlyWithinSameProject() throws {
        try makeProjectRoots()
        try linkWorkers()
        let parent = UUID().uuidString.lowercased()
        try execute(state, """
            UPDATE threads SET id='\(parent)' WHERE id='alpha';
            UPDATE thread_spawn_edges SET parent_thread_id='\(parent)';
            UPDATE threads SET cwd='/b/app',updated_at=1 WHERE id='beta';
            WITH RECURSIVE seq(x) AS (SELECT 1 UNION ALL SELECT x+1 FROM seq WHERE x<40)
            INSERT INTO threads(id,cwd,updated_at,archived) SELECT 'new-'||x, '/other', \(now-80)+x, 0 FROM seq;
            """)
        try makeHistory("""
            INSERT INTO thread_turns VALUES ('\(parent)','turn',1,'inProgress',\(now-6),NULL);
            """)
        let group = try XCTUnwrap(read().groups.first { $0.title == "Moon Studio" })
        let session = try XCTUnwrap(group.sessions.first { $0.id == parent })
        XCTAssertEqual(Set(session.workers.map(\.id)), [parent,"beta"])
        XCTAssertEqual(SessionLink(session: session, clicked: "beta")?.url.absoluteString, "codex://threads/\(parent)")
        XCTAssertEqual(read("/a/app").workers.map(\.id), [parent])
        try execute(state, "UPDATE project_roots SET project_id='two' WHERE path='/b/app'")
        XCTAssertFalse(read().workers.contains { $0.id == "beta" })
    }

    // Stable thread identity can outlive the database key for its current history.
    private func splitHistory(_ ext: String = ".jsonl") throws -> (String, String) {
        let id = UUID().uuidString.lowercased()
        let key = UUID().uuidString.lowercased()
        try makeThreads()
        try execute(state, """
            ALTER TABLE threads ADD COLUMN rollout_path TEXT;
            UPDATE threads SET id='\(id)',rollout_path='/mock/rollout-2026-12-22T22-01-00-\(id)_\(key)\(ext)'
                WHERE id='gamma';
            """)
        try makeHistory("""
            INSERT INTO thread_turns VALUES
                ('alpha','lead',1,'inProgress',\(now-6),NULL),
                ('\(id)','old',300,'interrupted',\(now-100),\(now-90)),
                ('\(key)','new',2,'inProgress',\(now-3),NULL);
            INSERT INTO thread_items VALUES
                ('\(key)','new',3,'agentMessage',\((now-1)*1000),\((now-1)*1000),NULL);
            """)
        return (id, key)
    }

    @MainActor
    func testCrossProjectActiveListFollowsCurrentHistoryKey() async throws {
        let (id, key) = try splitHistory()
        let store = CrewStore(project: nil, home: root, defaults: nil)
        store.refresh()
        for _ in 0..<100 where store.snapshot.workers.isEmpty { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(Set(store.visibleGroups.map(\.id)), Set(["/a/app","/b/app"]))
        let current = try XCTUnwrap(store.snapshot.workers.first { $0.id == id })
        XCTAssertEqual(current.activity, .generating)
        XCTAssertFalse(store.snapshot.workers.contains { $0.id == key })
        XCTAssertEqual(read("/b/app").workers.map(\.id), [id])
        XCTAssertEqual(read("/a/app").workers.filter(\.isRunning).map(\.id), ["alpha"])
        try execute(history, "UPDATE thread_turns SET status='completed',completed_at=\(now) WHERE thread_id='\(key)'")
        store.refresh()
        for _ in 0..<100 where store.visibleGroups.count != 1 { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(store.visibleGroups.map(\.id), ["/a/app"])
        let done = try XCTUnwrap(store.snapshot.workers.first { $0.id == id })
        XCTAssertEqual(done.activity, .idle)
        XCTAssertEqual(done.seed, current.seed)
    }

    func testSplitHistoryBeyondRecentLimitAndCache() throws {
        let (id, key) = try splitHistory(".jsonl.zst")
        try execute(state, """
            UPDATE threads SET updated_at=1 WHERE id='\(id)';
            WITH RECURSIVE ids(x) AS (SELECT 1 UNION ALL SELECT x+1 FROM ids WHERE x<40)
            INSERT INTO threads(id,cwd,updated_at,archived) SELECT 'older-'||x,'/a/app',\(now),0 FROM ids;
            """)
        let provider = LocalProvider(home: root)
        for _ in 0..<2 {
            XCTAssertEqual(provider.read().workers.first { $0.id == id }?.activity, .generating)
        }
        try execute(history, "INSERT INTO thread_turns VALUES ('\(id)','newest',301,'completed',\(now-1),\(now))")
        XCTAssertFalse(provider.read().workers.contains { $0.id == id })
        XCTAssertEqual(read("/b/app").workers.first?.activity, .idle)
        XCTAssertFalse(read().workers.contains { $0.id == key })
    }

    func testNeverBorrowAnotherIndexedSessionsHistory() throws {
        let (id, key) = try splitHistory()
        try execute(state, "INSERT INTO threads(id,cwd,updated_at,archived) VALUES ('\(key)','/c/app',\(now),1)")
        XCTAssertEqual(read("/b/app").workers.first?.activity, .idle)
        try execute(state, "UPDATE threads SET rollout_path='/mock/another_\(key).jsonl' WHERE id='\(id)'")
        try execute(state, "DELETE FROM threads WHERE id='\(key)'")
        XCTAssertEqual(read("/b/app").workers.first?.activity, .idle)
    }

    func testUnprojectedHistoryDoesNotReuseStaleTerminalTurn() throws {
        let (id, key) = try splitHistory()
        try execute(history, "DELETE FROM thread_turns WHERE thread_id='\(key)'")
        let worker = try XCTUnwrap(read().workers.first { $0.id == id })
        XCTAssertEqual(worker.activity, .unknown)
        XCTAssertFalse(worker.active)
    }

    func testMissingOrDamagedStateDoesNotCreateDatabaseOrInventWorkers() throws {
        XCTAssertTrue(read().workers.isEmpty)
        XCTAssertFalse(read().note.isEmpty)
        XCTAssertEqual(read().health, .indexUnavailable)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: root.path), [])
        let garbage = Data("unrecognized data".utf8)
        try garbage.write(to: state)
        XCTAssertTrue(read().workers.isEmpty)
        XCTAssertFalse(read().note.isEmpty)
        XCTAssertEqual(try Data(contentsOf: state), garbage)
    }

    func testMissingHistoryUsesOnlySessionMetadataAndExactProject() throws {
        try makeThreads()
        let snapshot = read()
        XCTAssertEqual(snapshot.health, .historyUnavailable)
        XCTAssertEqual(snapshot.groups.count, 2)
        XCTAssertEqual(snapshot.workers.map(\.id).sorted(), ["alpha", "beta", "gamma"])
        XCTAssertEqual(snapshot.workers.first { $0.id == "alpha" }?.name, "界面")
        XCTAssertEqual(snapshot.workers.first { $0.id == "beta" }?.name, "画工")
        XCTAssertTrue(snapshot.workers.allSatisfy { !$0.name.isEmpty && $0.activity == .unknown && !$0.isRunning })
        XCTAssertFalse(String(describing: snapshot).contains("SECRET"))
        XCTAssertEqual(read("/a/app").workers.map(\.id).sorted(), ["alpha", "beta"])
        XCTAssertTrue(read("/a").workers.isEmpty)
        XCTAssertTrue(read("/a/app' OR 1=1 --").workers.isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: history.path))
    }

    func testLatestTurnOverridesEarlierActivityAndNoFilesAreWritten() throws {
        try makeThreads()
        try makeHistory("""
            INSERT INTO thread_turns VALUES
                ('alpha','old',1,'inProgress',\(now - 4),NULL),
                ('alpha','new',3,'completed',\(now - 2),\(now)),
                ('beta','new',2,'failed',\(now - 1),\(now)),
                ('gamma','new',1,'interrupted',\(now - 1),\(now));
            INSERT INTO thread_items VALUES ('alpha','old',2,'webSearch',\(now * 1000),\(now * 1000),NULL);
            """)
        let original = try [state, history].map { try Data(contentsOf: $0) }
        let snapshot = read()
        XCTAssertEqual(snapshot.workers.first { $0.id == "alpha" }?.activity, .idle)
        XCTAssertEqual(snapshot.workers.first { $0.id == "beta" }?.activity, .error)
        XCTAssertEqual(snapshot.workers.first { $0.id == "gamma" }?.activity, .idle)
        XCTAssertTrue(snapshot.workers.allSatisfy { !$0.isRunning })
        XCTAssertEqual(try [state, history].map { try Data(contentsOf: $0) }, original)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: root.path).sorted(),
                       [state.lastPathComponent, history.lastPathComponent].sorted())
    }

    func testSpecificActivitiesRequireFreshUnfinishedEvidenceInCurrentTurn() throws {
        try makeThreads()
        let tick = now * 1000
        try makeHistory("""
            INSERT INTO thread_turns VALUES
                ('alpha','1',1,'inProgress',\(now - 6),NULL),
                ('beta','1',1,'inProgress',\(now - 6),NULL),
                ('gamma','1',1,'inProgress',\(now - 6),NULL);
            INSERT INTO thread_items VALUES
                ('alpha','1',2,'webSearch',\(tick),\(tick),NULL),
                ('beta','1',2,'fileChange',\(tick),\(tick),NULL),
                ('gamma','1',2,'webSearch',\(tick),\(tick),NULL),
                ('gamma','1',3,'commandExecution',\(tick),\(tick),NULL);
            """)
        let snapshot = read()
        XCTAssertEqual(snapshot.workers.first { $0.id == "alpha" }?.activity, .researching)
        XCTAssertEqual(snapshot.workers.first { $0.id == "beta" }?.activity, .implementing)
        XCTAssertEqual(snapshot.workers.first { $0.id == "gamma" }?.activity, .running)
        XCTAssertTrue(snapshot.workers.allSatisfy(\.isRunning))
        try execute(history, """
            UPDATE thread_items SET completed_at_ms = \(tick) WHERE thread_id='alpha';
            UPDATE thread_items SET started_at_ms = NULL WHERE thread_id='beta';
            UPDATE thread_items SET item_type='requestUserInput' WHERE thread_id='gamma';
            """)
        XCTAssertTrue(read().workers.allSatisfy { $0.activity == .running && $0.isRunning })
    }

    func testStaleUnsupportedAndIncompleteTurnsDoNotRaiseAlerts() throws {
        try makeThreads()
        let old = now - 3600
        try makeHistory("""
            INSERT INTO thread_turns VALUES
                ('alpha','1',1,'inProgress',\(old),NULL),
                ('beta','1',1,'failed',\(now),NULL),
                ('gamma','1',1,'futureStatus',\(now),NULL);
            INSERT INTO thread_items VALUES
                ('alpha','1',2,'fileChange',\(old * 1000),\(old * 1000),NULL);
            """)
        XCTAssertEqual(read().workers.count, 3)
        XCTAssertTrue(read().workers.allSatisfy { $0.activity == .unknown && !$0.isRunning })
    }

    func testProjectFilterBeforeLimitAndNewestSessionsFirst() throws {
        try makeThreads()
        try execute(state, """
            WITH RECURSIVE seq(x) AS (SELECT 1 UNION ALL SELECT x+1 FROM seq WHERE x<40)
            INSERT INTO threads(id,cwd,updated_at,archived)
            SELECT 'new-'||x, '/other', \(now - 20)+x, 0 FROM seq;
            """)
        let workers = read().workers
        XCTAssertEqual(workers.count, 30)
        XCTAssertTrue(workers.contains { $0.id == "new-40" })
        XCTAssertFalse(workers.contains { $0.id == "new-1" })
        XCTAssertEqual(read("/b/app").workers.map(\.id), ["gamma"])
    }

    func testCommittedSnapshotDuringWALWriteAndNoNewSidecarsAfterShutdown() throws {
        try makeThreads()
        var writer: OpaquePointer?
        XCTAssertEqual(sqlite3_open(state.path, &writer), SQLITE_OK)
        defer { sqlite3_close(writer) }
        XCTAssertEqual(sqlite3_exec(writer, """
            PRAGMA journal_mode=WAL;
            UPDATE threads SET name='Renamed' WHERE id='alpha';
            BEGIN IMMEDIATE;
            UPDATE threads SET name='SECRET' WHERE id='alpha';
            """, nil, nil, nil), SQLITE_OK)
        let snapshot = read()
        XCTAssertEqual(snapshot.workers.first { $0.id == "alpha" }?.name, "Renamed")
        XCTAssertEqual(sqlite3_exec(writer, "ROLLBACK", nil, nil, nil), SQLITE_OK)
        XCTAssertEqual(sqlite3_close(writer), SQLITE_OK)
        writer = nil
        try clearClosedFixtureSidecars(state)
        let before = try FileManager.default.contentsOfDirectory(atPath: root.path)
        XCTAssertFalse(before.contains("state_5.sqlite-wal"))
        XCTAssertEqual(read().workers.first { $0.id == "alpha" }?.name, "Renamed")
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: root.path), before)
    }

    func testDatabaseBusyIsBoundedAndRecovers() throws {
        try makeThreads()
        var writer: OpaquePointer?
        XCTAssertEqual(sqlite3_open(state.path, &writer), SQLITE_OK)
        defer { sqlite3_close(writer) }
        XCTAssertEqual(sqlite3_exec(writer, "BEGIN EXCLUSIVE", nil, nil, nil), SQLITE_OK)
        let start = ProcessInfo.processInfo.systemUptime
        XCTAssertEqual(read().health, .busy)
        XCTAssertLessThan(ProcessInfo.processInfo.systemUptime - start, 1)
        XCTAssertEqual(sqlite3_exec(writer, "ROLLBACK", nil, nil, nil), SQLITE_OK)
        XCTAssertEqual(read().workers.count, 3)
    }

    func testFutureAndInconsistentActivityTimestampsAreNotAccepted() throws {
        try makeThreads()
        try makeHistory("""
            INSERT INTO thread_turns VALUES
                ('alpha','1',1,'inProgress',\(now+300),NULL),
                ('beta','1',1,'completed',\(now),\(now-1)),
                ('gamma','1',1,'inProgress',\(now),\(now));
            """)
        let workers = read().workers
        XCTAssertEqual(workers.count, 3)
        XCTAssertTrue(workers.allSatisfy { $0.activity == .unknown && !$0.isRunning })
    }

    func testSelectedHomeAliasButNotDatabaseFileAliasIsAllowed() throws {
        try makeThreads()
        let alias = root.appendingPathComponent("alias")
        try FileManager.default.createSymbolicLink(at: alias, withDestinationURL: root)
        XCTAssertEqual(LocalProvider(home: alias).read().workers.count, 3)
        let target = root.appendingPathComponent("original.sqlite")
        try FileManager.default.moveItem(at: state, to: target)
        try FileManager.default.createSymbolicLink(at: state, withDestinationURL: target)
        XCTAssertTrue(read().workers.isEmpty)
    }

    func testInternalReviewSessionsAreExcludedWhenSourceIsAvailable() throws {
        try makeThreads()
        try execute(state, """
            ALTER TABLE threads ADD COLUMN thread_source TEXT;
            UPDATE threads SET thread_source='guardian_review' WHERE id='gamma';
            """)
        XCTAssertEqual(read().workers.map(\.id).sorted(), ["alpha", "beta"])
        XCTAssertTrue(read("/b/app").workers.isEmpty)
    }

    @MainActor
    func testRapidLocalRefreshPreservesOnlyScopedDatabaseRecords() async throws {
        try makeThreads()
        try execute(state, """
            WITH RECURSIVE seq(x) AS (SELECT 1 UNION ALL SELECT x+1 FROM seq WHERE x<40)
            INSERT INTO threads(id,cwd,name,updated_at,archived)
            SELECT 'real-'||x, '/long/path', 'Session-'||x, \(now)+x, 0 FROM seq;
            """)
        let store = CrewStore(project: "/long/path", home: root, defaults: nil)
        XCTAssertTrue(store.snapshot.workers.isEmpty)
        for _ in 0..<4 { store.refresh() }
        for _ in 0..<100 where store.snapshot.workers.isEmpty {
            try await Task.sleep(for: .milliseconds(20))
        }
        let live = store.snapshot
        XCTAssertEqual(live.workers.count, 30)
        XCTAssertTrue(live.workers.allSatisfy { $0.id.hasPrefix("real-") })
        XCTAssertTrue(store.visibleGroups.isEmpty)
        store.toggleHistory()
        XCTAssertGreaterThan(store.listHeight, store.visibleHeight)
        XCTAssertLessThanOrEqual(store.size.height, 500)
        store.setLanguage(.simplifiedChinese)
        store.toggleHistory()
        XCTAssertEqual(store.snapshot, live)
        XCTAssertTrue(store.visibleGroups.isEmpty)
    }

    @MainActor
    func testMissingLocalIndexNeverFallsBackToOfflineSamplesAndRecovers() async throws {
        let store = CrewStore(project: "/a/app", home: root, defaults: nil)
        XCTAssertTrue(store.snapshot.workers.isEmpty)
        store.refresh()
        for _ in 0..<100 where store.snapshot.health != .indexUnavailable {
            try await Task.sleep(for: .milliseconds(20))
        }
        XCTAssertEqual(store.snapshot.health, .indexUnavailable)
        store.toggleHistory()
        XCTAssertTrue(store.visibleGroups.isEmpty)
        try makeThreads()
        try makeHistory("""
            INSERT INTO thread_turns VALUES ('alpha','t',1,'inProgress',\(now-3),NULL);
            """)
        store.refresh()
        for _ in 0..<100 where store.snapshot.health != .ready {
            try await Task.sleep(for: .milliseconds(20))
        }
        XCTAssertEqual(store.snapshot.health, .ready)
        XCTAssertEqual(store.snapshot.workers.map(\.id).sorted(), ["alpha", "beta"])
        store.toggleHistory()
        XCTAssertEqual(store.visibleGroups.flatMap(\.workers).map(\.id), ["alpha"])
    }

    // Darwin can retain empty sidecars after a successful final checkpoint.
    // Only clean the test's own closed, synthetic databases.
    private func clearClosedFixtureSidecars(_ file: URL) throws {
        for suffix in ["-wal", "-shm"] {
            let sidecar = URL(fileURLWithPath: file.path + suffix)
            if FileManager.default.fileExists(atPath: sidecar.path) {
                try FileManager.default.removeItem(at: sidecar)
            }
        }
    }

    private func makeClosedWALs() throws {
        try makeThreads()
        try makeHistory("""
            INSERT INTO thread_turns VALUES
                ('alpha','1',1,'inProgress',\(now - 6),NULL),
                ('beta','1',1,'completed',\(now - 3),\(now));
            """)
        for file in [state, history] {
            try execute(file, "PRAGMA journal_mode=WAL; PRAGMA user_version=7; PRAGMA wal_checkpoint(TRUNCATE);")
            try clearClosedFixtureSidecars(file)
            let data = try Data(contentsOf: file)
            XCTAssertEqual(Array(data[18...19]), [2, 2])
        }
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: root.path).sorted(),
                       [state.lastPathComponent, history.lastPathComponent].sorted())
    }

    func testBothCheckpointedWALDatabasesReadWithoutCreatingSidecars() throws {
        try makeClosedWALs()
        let before = try [state, history].map { try Data(contentsOf: $0) }
        let snapshot = read("/a/app")
        XCTAssertEqual(snapshot.health, .ready)
        XCTAssertEqual(snapshot.workers.count, 2)
        XCTAssertEqual(snapshot.workers.first { $0.id == "alpha" }?.isRunning, true)
        XCTAssertEqual(snapshot.workers.first { $0.id == "beta" }?.activity, .idle)
        XCTAssertEqual(try [state, history].map { try Data(contentsOf: $0) }, before)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: root.path).sorted(),
                       [state.lastPathComponent, history.lastPathComponent].sorted())
    }

    func testWALWithSingleSidecarRejectsIncompleteSnapshot() throws {
        try makeClosedWALs()
        for suffix in ["-wal", "-shm"] {
            let sidecar = URL(fileURLWithPath: history.path + suffix)
            try Data("orphan".utf8).write(to: sidecar)
            let snapshot = read()
            XCTAssertEqual(snapshot.health, .busy)
            XCTAssertEqual(snapshot.workers.count, 3)
            XCTAssertTrue(snapshot.workers.allSatisfy { !$0.isRunning && $0.activity == .unknown })
            XCTAssertEqual(try Data(contentsOf: sidecar), Data("orphan".utf8))
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: root.path).count, 3)
            try FileManager.default.removeItem(at: sidecar)
        }
    }

    func testCheckpointedWALRejectsInconsistentHeaderOrLength() throws {
        try makeClosedWALs()
        var damaged = try Data(contentsOf: state)
        damaged[95] ^= 1   // version-valid-for no longer matches change counter
        try damaged.write(to: state)
        XCTAssertTrue(read().workers.isEmpty)
        damaged[95] ^= 1
        damaged.append(0)  // non-integral page count
        try damaged.write(to: state)
        XCTAssertTrue(read().workers.isEmpty)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: root.path).count, 2)
    }

    private func linkWorkers() throws {
        try execute(state, """
            ALTER TABLE threads ADD COLUMN agent_path TEXT;
            UPDATE threads SET agent_path='/root/design' WHERE id='beta';
            CREATE TABLE thread_spawn_edges(child_thread_id TEXT PRIMARY KEY, parent_thread_id TEXT NOT NULL, status TEXT NOT NULL);
            INSERT INTO thread_spawn_edges VALUES ('beta','alpha','active');
            """)
    }

    func testActiveChildRetainsParentBeyondHistoryLimit() throws {
        try makeThreads()
        try linkWorkers()
        try execute(state, """
            WITH RECURSIVE seq(x) AS (SELECT 1 UNION ALL SELECT x+1 FROM seq WHERE x<70)
            INSERT INTO threads(id,cwd,updated_at,archived)
            SELECT 'new-'||x, '/a/app', \(now - 80)+x, 0 FROM seq;
            UPDATE threads SET updated_at=\(now - 200) WHERE id IN ('alpha','beta');
            """)
        try makeHistory("""
            INSERT INTO thread_turns VALUES
                ('alpha','1',1,'completed',\(now - 400),\(now - 350)),
                ('beta','1',1,'inProgress',\(now - 200),NULL);
            """)
        let result = read("/a/app")
        let child = try XCTUnwrap(result.workers.first { $0.id == "beta" })
        XCTAssertEqual(child.parentID, "alpha")
        XCTAssertEqual(child.agentPath, "/root/design")
        let active = result.groups.flatMap(\.sessions).filter(\.isActive)
        XCTAssertEqual(active.map(\.id), ["alpha"])
        XCTAssertEqual(active.first?.workers.map(\.id), ["alpha", "beta"])
        XCTAssertFalse(result.workers.contains { $0.id == "new-1" })
    }

    func testLifecycleTransitionsDoNotInventThinkingOrOutput() throws {
        try makeThreads()
        try makeHistory("""
            INSERT INTO thread_turns VALUES ('alpha','t',1,'inProgress',\(now - 4),NULL);
            INSERT INTO thread_items VALUES ('alpha','t',2,'reasoning',\(now*1000),\(now*1000),\(now*1000));
            """)
        let provider = LocalProvider(home: root, project: "/a/app")
        func worker() throws -> Worker { try XCTUnwrap(provider.read().workers.first { $0.id == "alpha" }) }
        XCTAssertEqual(try worker().activity, .running)
        XCTAssertEqual(try worker().recentPhase, .thinking)
        try execute(history, "UPDATE thread_items SET item_type='agentMessage'")
        XCTAssertEqual(try worker().activity, .running)
        XCTAssertEqual(try worker().recentPhase, .generating)
        try execute(history, "UPDATE thread_turns SET status='completed', completed_at=\(now)")
        XCTAssertEqual(try worker().activity, .idle)
        XCTAssertNil(try worker().recentPhase)
        XCTAssertFalse(try worker().isRunning)
        try execute(history, "INSERT INTO thread_turns VALUES ('alpha','t2',3,'inProgress',\(now),NULL)")
        XCTAssertTrue(try worker().isRunning)
        try execute(history, "UPDATE thread_turns SET status='failed', completed_at=\(now) WHERE turn_id='t2'")
        XCTAssertEqual(try worker().activity, .error)
        XCTAssertFalse(try worker().isRunning)
    }

    func testLivePhaseNeedsRecentUnfinishedEvidence() throws {
        try makeThreads()
        let tick = now * 1000
        try makeHistory("""
            INSERT INTO thread_turns VALUES
                ('alpha','t',1,'inProgress',\(now - 90),NULL),
                ('beta','t',1,'inProgress',\(now - 90),NULL),
                ('gamma','t',1,'inProgress',\(now - 90),NULL);
            INSERT INTO thread_items VALUES
                ('alpha','t',2,'reasoning',\(tick),\(tick),NULL),
                ('beta','t',2,'agentMessage',\(tick),\(tick),NULL),
                ('gamma','t',2,'reasoning',\(tick),NULL,NULL);
            """)
        let current = read()
        XCTAssertEqual(current.workers.first { $0.id == "alpha" }?.activity, .thinking)
        XCTAssertEqual(current.workers.first { $0.id == "beta" }?.activity, .generating)
        XCTAssertEqual(current.workers.first { $0.id == "gamma" }?.activity, .running)
        XCTAssertTrue(current.workers.allSatisfy { $0.isRunning && $0.recentPhase == nil })
        try execute(history, """
            UPDATE thread_items SET created_at_ms=\(tick - 40000), started_at_ms=\(tick - 40000);
            UPDATE thread_items SET completed_at_ms=\(tick - 35000) WHERE thread_id='beta';
            """)
        let older = read()
        XCTAssertEqual(older.workers.count, 3)
        XCTAssertTrue(older.workers.allSatisfy { $0.activity == .running && $0.recentPhase == nil })
    }

    @MainActor
    func testHistoryToggleWithActiveAndInactiveSubagents() async throws {
        try makeThreads()
        try linkWorkers()
        try makeHistory("""
            INSERT INTO thread_turns VALUES
                ('alpha','t',1,'inProgress',\(now - 4),NULL),
                ('beta','t',1,'completed',\(now - 6),\(now - 5)),
                ('gamma','t',1,'completed',\(now - 6),\(now - 5));
            """)
        let store = CrewStore(project: nil, home: root, defaults: nil)
        store.refresh()
        for _ in 0..<100 where store.snapshot.workers.isEmpty { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(store.visibleGroups.flatMap(\.sessions).map(\.id), ["alpha"])
        XCTAssertEqual(store.visibleGroups.flatMap(\.sessions).flatMap(\.workers).map(\.id), ["alpha","beta"])
        let original = store.size.height
        store.toggleSession("alpha")
        XCTAssertTrue(store.collapsedSessions.contains("alpha"))
        XCTAssertLessThan(store.size.height, original)
        store.toggleSession("alpha")
        XCTAssertEqual(store.size.height, original)
        store.toggleHistory()
        XCTAssertEqual(store.visibleGroups.flatMap(\.sessions).map(\.id).sorted(), ["alpha","gamma"])
        store.toggleHistory()
        try execute(history, "UPDATE thread_turns SET status='completed',completed_at=\(now) WHERE thread_id='alpha'")
        store.refresh()
        for _ in 0..<100 where !store.visibleGroups.isEmpty { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertTrue(store.visibleGroups.isEmpty)
        XCTAssertEqual(store.snapshot.workers.count, 3)
        store.toggleHistory()
        XCTAssertEqual(store.visibleGroups.flatMap(\.sessions).map(\.id).sorted(), ["alpha","gamma"])
    }

    @MainActor
    func testCommittedWALUpdatesReachStoreWithoutManualRefresh() async throws {
        try makeThreads()
        try makeHistory("""
            INSERT INTO thread_turns VALUES ('alpha','t',1,'completed',\(now-10),\(now-5));
            """)
        var writer: OpaquePointer?
        XCTAssertEqual(sqlite3_open(history.path, &writer), SQLITE_OK)
        defer { sqlite3_close(writer) }
        func write(_ sql: String) throws {
            let code = sqlite3_exec(writer, sql, nil, nil, nil)
            guard code == SQLITE_OK else { throw NSError(domain: "writer", code: Int(code)) }
        }
        try write("PRAGMA journal_mode=WAL; PRAGMA user_version=8;")
        let store = CrewStore(project: "/a/app", home: root, defaults: nil)
        func awaitActivity(_ expected: Activity) async throws {
            for _ in 0..<120 {
                if store.snapshot.workers.first(where: { $0.id == "alpha" })?.activity == expected { return }
                try await Task.sleep(for: .milliseconds(20))
            }
            XCTFail("No WAL event reached the store for \(expected), health \(store.snapshot.health)")
        }
        store.refresh()
        try await awaitActivity(.idle)
        XCTAssertTrue(store.visibleGroups.isEmpty)
        try write("INSERT INTO thread_turns VALUES ('alpha','t2',2,'inProgress',\(now),NULL)")
        try await awaitActivity(.running)
        XCTAssertEqual(store.visibleGroups.flatMap(\.sessions).map(\.id), ["alpha"])
        try write("UPDATE thread_turns SET status='completed', completed_at=\(now) WHERE turn_id='t2'")
        try await awaitActivity(.idle)
        XCTAssertTrue(store.visibleGroups.isEmpty)
        let sample = PreviewSamples.snapshot(0)
        let offline = CrewStore(project: "/a/app", home: root, defaults: nil, initialSnapshot: sample)
        offline.refresh()
        try write("INSERT INTO thread_turns VALUES ('alpha','t3',3,'inProgress',\(now),NULL)")
        try await awaitActivity(.running)
        XCTAssertEqual(store.visibleGroups.flatMap(\.workers).map(\.id), ["alpha"])
        XCTAssertEqual(offline.snapshot, sample)
        offline.setLanguage(.simplifiedChinese)
        offline.refresh()
        try await Task.sleep(for: .milliseconds(250))
        XCTAssertEqual(offline.snapshot, sample)
        XCTAssertEqual(offline.visibleGroups.flatMap(\.workers).count, 3)
    }

    func testExpiredListRetainsOnlyEligibleActiveFamilyAcrossMultipleLevels() throws {
        try makeThreads()
        try linkWorkers()
        try execute(state, """
            ALTER TABLE threads ADD COLUMN thread_source TEXT;
            UPDATE threads SET updated_at=\(now-300);
            INSERT INTO threads(id,cwd,updated_at,archived,thread_source) VALUES
              ('sibling','/a/app',\(now-360),0,NULL),
              ('grandchild','/a/app',\(now-350),0,NULL),
              ('review','/a/app',\(now-340),0,'guardian_review');
            INSERT INTO thread_spawn_edges VALUES
              ('sibling','alpha','completed'), ('grandchild','sibling','completed'),
              ('archived','alpha','completed'), ('gamma','alpha','completed'),
              ('review','alpha','completed');
            WITH RECURSIVE seq(x) AS (SELECT 1 UNION ALL SELECT x+1 FROM seq WHERE x<60)
            INSERT INTO threads(id,cwd,updated_at,archived)
            SELECT 'new-'||x, '/a/app', \(now)-x, 0 FROM seq;
            """)
        try makeHistory("""
            INSERT INTO thread_turns VALUES
              ('alpha','1',1,'completed',\(now-400),\(now-330)),
              ('beta','1',1,'inProgress',\(now-150),NULL),
              ('sibling','1',1,'completed',\(now-400),\(now-390)),
              ('grandchild','1',1,'completed',\(now-430),\(now-410));
            """)
        let provider = LocalProvider(home: root)
        for _ in 0..<2 {
            let snapshot = provider.read()
            let active = snapshot.groups.flatMap(\.sessions).filter(\.isActive)
            XCTAssertEqual(active.map(\.id), ["alpha"])
            XCTAssertEqual(active.first?.workers.map(\.id).sorted(), ["alpha","beta","grandchild","sibling"])
            XCTAssertFalse(snapshot.workers.contains { ["archived","gamma","review"].contains($0.id) })
        }
        try execute(history, "UPDATE thread_turns SET status='completed', completed_at=\(now) WHERE thread_id='beta'")
        XCTAssertTrue(provider.read().workers.allSatisfy { $0.id.hasPrefix("new-") })
    }

    private func questionFixture(child: Bool = false) throws {
        try makeThreads()
        try linkWorkers()
        if !child {
            try execute(state, """
                UPDATE thread_spawn_edges SET child_thread_id='alpha', parent_thread_id='beta';
                UPDATE threads SET agent_path=CASE WHEN id='alpha' THEN '/root/design' END;
                """)
        }
        try makeHistory("""
            ALTER TABLE thread_items ADD COLUMN item_json TEXT;
            INSERT INTO thread_turns VALUES
                ('alpha','main',1,'inProgress',\(now-30),NULL),
                ('beta','ask',1,'inProgress',\(now-30),NULL),
                ('gamma','other',1,'inProgress',\(now-30),NULL);
            INSERT INTO thread_items VALUES
                ('beta','ask',1,'userMessage',\((now-28)*1000),NULL,NULL,'{}'),
                ('beta','ask',2,'agentMessage',\((now-22)*1000),NULL,NULL,
                  '{"delivery":"async","questions":[{"title":"PRIVATE","options":["A","B"]}]}'),
                ('beta','ask',3,'commandExecution',\((now-18)*1000),NULL,NULL,NULL),
                ('gamma','other',4,'userMessage',\((now-15)*1000),NULL,NULL,'{}');
            """)
    }

    @MainActor
    func testConcurrentProjectsKeepTurnOrderThroughAlternatingWrites() async throws {
        try makeThreads()
        try execute(state, """
            UPDATE threads SET updated_at=\(now-35);
            INSERT INTO threads(id,cwd,name,updated_at,archived) VALUES
                ('delta','/b/app','Delta',\(now-33),0),
                ('echo','/c/app','Echo',\(now-32),0),
                ('foxtrot','/c/app','Foxtrot',\(now-31),0);
            """)
        try makeHistory("""
            INSERT INTO thread_turns VALUES
                ('alpha','t',1,'inProgress',\(now-80),NULL),
                ('beta','t',1,'inProgress',\(now-50),NULL),
                ('gamma','t',1,'inProgress',\(now-40),NULL),
                ('delta','t',1,'inProgress',\(now-70),NULL),
                ('echo','t',1,'inProgress',\(now-60),NULL),
                ('foxtrot','t',1,'inProgress',\(now-90),NULL);
            """)
        let store = CrewStore(project: nil, home: root, defaults: nil)
        let ids = ["alpha", "delta", "foxtrot", "beta", "gamma", "echo"]
        for i in 0..<24 {
            let id = ids[i % ids.count]
            let kind = i.isMultiple(of: 2) ? "webSearch" : "fileChange"
            try execute(history, """
                INSERT INTO thread_items VALUES
                  ('\(id)','t',\(i+2),'\(kind)',\((now-1)*1000),\((now-1)*1000),NULL)
                """)
            try execute(state, "UPDATE threads SET updated_at=\(now-24+i) WHERE id='\(id)'")
            store.refresh()
            let phase: Activity = i.isMultiple(of: 2) ? .researching : .implementing
            for _ in 0..<100 {
                if let first = store.snapshot.workers.first, first.id == id, first.activity == phase { break }
                try await Task.sleep(for: .milliseconds(20))
            }
            XCTAssertEqual(store.snapshot.workers.first?.id, id)
            XCTAssertEqual(store.snapshot.workers.first?.activity, phase)
            let groups = store.visibleGroups
            XCTAssertEqual(groups.map(\.id), ["/b/app", "/a/app", "/c/app"])
            XCTAssertEqual(groups.map { $0.sessions.map(\.id) },
                           [["gamma", "delta"], ["beta", "alpha"], ["echo", "foxtrot"]])
            XCTAssertEqual(store.snapshot.primary?.id, "gamma")
        }
        try execute(history, """
            UPDATE thread_turns SET status='completed',completed_at=\(now-2) WHERE thread_id='foxtrot';
            INSERT INTO thread_turns VALUES ('foxtrot','new',50,'inProgress',\(now),NULL);
            """)
        store.refresh()
        for _ in 0..<100 where store.snapshot.primary?.id != "foxtrot" {
            try await Task.sleep(for: .milliseconds(20))
        }
        XCTAssertEqual(store.visibleGroups.map(\.id), ["/c/app", "/b/app", "/a/app"])
        XCTAssertEqual(store.visibleGroups.first?.sessions.map(\.id), ["foxtrot", "echo"])
    }

    func testChildQuestionPreservesOrderAndNeverRequestsUserInput() throws {
        try questionFixture(child: true)
        try execute(state, """
            INSERT INTO threads(id,cwd,name,updated_at,archived) VALUES ('solo','/a/app','Solo',\(now-5),0);
            UPDATE threads SET updated_at=\(now+1) WHERE id='beta';
            """)
        try execute(history, """
            UPDATE thread_turns SET started_at=\(now-60) WHERE thread_id='alpha';
            UPDATE thread_turns SET started_at=\(now-15) WHERE thread_id='gamma';
            INSERT INTO thread_turns VALUES ('solo','s',1,'inProgress',\(now-45),NULL);
            """)
        let asked = read()
        XCTAssertEqual(asked.groups.map(\.project), ["/b/app", "/a/app"])
        XCTAssertEqual(asked.groups.last?.sessions.map(\.id), ["solo", "alpha"])
        XCTAssertEqual(asked.waiting, 0)
        let child = try XCTUnwrap(asked.workers.first { $0.id == "beta" })
        XCTAssertEqual(child.activity, .running)
        XCTAssertNil(child.waitingSince)
        try execute(history, """
            INSERT INTO thread_items VALUES ('beta','ask',4,'userMessage',\((now-9)*1000),NULL,NULL,'{}')
            """)
        let replied = read()
        XCTAssertEqual(replied.groups.map(\.project), ["/b/app", "/a/app"])
        XCTAssertEqual(replied.groups.last?.sessions.map(\.id), ["solo", "alpha"])
        XCTAssertEqual(replied.groups.last?.sessions.last?.workers.map(\.id), ["alpha", "beta"])
    }

    func testAsyncQuestionSurvivesToolsButNotAReplyOrANewTurn() throws {
        try questionFixture()
        let initial = read()
        XCTAssertEqual(initial.waiting, 1)
        XCTAssertEqual(initial.primary?.id, "beta")
        XCTAssertEqual(initial.primary?.activity, .waiting)
        XCTAssertEqual(initial.groups.first?.sessions.first?.id, "beta")
        XCTAssertFalse(String(describing: initial).contains("PRIVATE"))
        try execute(history, """
            INSERT INTO thread_items VALUES ('beta','ask',4,'userMessage',\((now-9)*1000),NULL,NULL,'{}')
            """)
        XCTAssertEqual(read().waiting, 0)
        try execute(history, """
            INSERT INTO thread_items SELECT thread_id,turn_id,5,item_type,\((now-8)*1000),NULL,NULL,item_json
                FROM thread_items WHERE thread_id='beta' AND rollout_ordinal=2
            """)
        XCTAssertEqual(read().waiting, 1)
        try execute(history, "INSERT INTO thread_turns VALUES ('beta','next',6,'inProgress',\(now-1),NULL)")
        XCTAssertEqual(read().waiting, 0)
    }

    func testOnlyExplicitQuestionsRaiseAttention() throws {
        try questionFixture()
        for payload in ["{}", "broken", #"{"text":"Need input?"}"#,
                        #"{"delivery":"async","questions":[]}"#,
                        #"{"questions":[{"title":"?"}]}"#,
                        #"{"delivery":"async","questions":[null]}"#] {
            try execute(history, "UPDATE thread_items SET item_json='\(payload)' WHERE rollout_ordinal=2")
            XCTAssertEqual(read().health, .ready)
            XCTAssertEqual(read().waiting, 0)
        }
    }

    func testEndedAndAbandonedQuestionsAreCleared() throws {
        try questionFixture()
        for state in ["failed","interrupted","completed"] {
            try execute(history, "UPDATE thread_turns SET status='\(state)', completed_at=\(now) WHERE thread_id='beta'")
            XCTAssertEqual(read().waiting, 0)
        }
        try execute(history, """
            UPDATE thread_turns SET started_at=\(now-200000), status='inProgress', completed_at=NULL WHERE thread_id='beta';
            UPDATE thread_items SET created_at_ms=\((now-1500)*1000) WHERE thread_id='beta';
            """)
        XCTAssertEqual(read().waiting, 1)
        try execute(history, "UPDATE thread_items SET created_at_ms=\((now-100000)*1000) WHERE thread_id='beta'")
        XCTAssertEqual(read().waiting, 0)
    }

    @MainActor
    func testQuestionRevealsCollapsedTeamAndClearsAfterReply() async throws {
        try questionFixture()
        try execute(history, "UPDATE thread_items SET item_type='agentDraft' WHERE rollout_ordinal=2")
        let store = CrewStore(project: nil, home: root, defaults: nil)
        store.refresh()
        for _ in 0..<100 where store.snapshot.workers.isEmpty { try await Task.sleep(for: .milliseconds(20)) }
        store.toggleSession("beta")
        store.toggle("/a/app")
        try execute(history, "UPDATE thread_items SET item_type='agentMessage' WHERE rollout_ordinal=2")
        store.refresh()
        for _ in 0..<100 where store.snapshot.waiting == 0 { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(store.snapshot.waiting, 1)
        XCTAssertTrue(store.collapsed.isEmpty)
        XCTAssertTrue(store.collapsedSessions.isEmpty)
        XCTAssertEqual(store.visibleGroups.first?.id, "/a/app")
        try execute(history, "INSERT INTO thread_items VALUES ('beta','ask',8,'userMessage',\(now*1000),NULL,NULL,'{}')")
        store.refresh()
        for _ in 0..<100 where store.snapshot.waiting > 0 { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(store.snapshot.waiting, 0)
    }

    @MainActor
    func testLocalNamesAreNotTranslatedAndFallbackNamesFollowLanguage() async throws {
        try makeThreads()
        try execute(state, """
            UPDATE threads SET name='会话 alpha' WHERE id='alpha';
            UPDATE threads SET name='Moonlight Station 🌙' WHERE id='beta';
            UPDATE threads SET cwd='/qa/项目';
            """)
        try makeHistory("""
            INSERT INTO thread_turns VALUES ('alpha','t',1,'inProgress',\(now - 6),NULL);
            """)
        let store = CrewStore(project: "/qa/项目", home: root, defaults: nil)
        store.refresh()
        for _ in 0..<100 where store.snapshot.workers.isEmpty {
            try await Task.sleep(for: .milliseconds(20))
        }
        store.toggleHistory()
        let original = store.snapshot
        XCTAssertEqual(original.workers.count, 3)
        for language in [CrewLanguage.english, .simplifiedChinese, .english] {
            store.setLanguage(language)
            XCTAssertEqual(store.language, language)
            XCTAssertTrue(store.showingHistory)
            XCTAssertEqual(store.snapshot, original)
            XCTAssertEqual(store.visibleGroups.first?.title(in: language), "项目")
            let names = Dictionary(uniqueKeysWithValues: store.snapshot.workers.map { ($0.id, $0.displayName(in: language)) })
            XCTAssertEqual(names["alpha"], "会话 alpha")
            XCTAssertEqual(names["beta"], "Moonlight Station 🌙")
            XCTAssertEqual(names["gamma"], language == .english ? "Session gamma" : "会话 gamma")
        }
    }

    func testProviderErrorsEmptyAndReadOnlyNotesSwitchWithoutRereading() throws {
        func verify(_ snapshot: Snapshot, _ message: SourceMessage) {
            XCTAssertEqual(snapshot.note(in: .english), message.text(in: .english))
            XCTAssertEqual(snapshot.note(in: .simplifiedChinese), message.text(in: .simplifiedChinese))
        }
        verify(read(), .indexUnavailable)
        try makeThreads()
        verify(read("/no/match"), .empty)
        verify(read(), .historyUnavailable)
        try makeHistory("")
        verify(read(), .noQuestions)
        try execute(history, "ALTER TABLE thread_items ADD COLUMN item_json TEXT")
        verify(read(), .questions)
    }

    @MainActor
    func testLocalizedLocalLayoutsFromSyntheticMetadata() async throws {
        // Only the desktop QA run requests visual artifacts. The regular suite
        // keeps the renders in memory. No session data comes from a real home.
        let export = ProcessInfo.processInfo.environment["POCKETHARDHATS_QA_VISUALS"] == "1"
        let directory = root.deletingLastPathComponent().appendingPathComponent("local-\(UUID())")
        if export {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
            print("Synthetic local previews in \(directory.path)")
        }

        func compare(_ scene: String, project: String = "/a/app", health: SourceHealth) async throws {
            let store = CrewStore(project: project, home: root, defaults: nil)
            let loading = store.snapshot
            store.refresh()
            for _ in 0..<100 where store.snapshot == loading {
                try await Task.sleep(for: .milliseconds(20))
            }
            XCTAssertNotEqual(loading, store.snapshot)
            XCTAssertEqual(store.snapshot.health, health)
            var renders = Set<Data>()
            for language in [CrewLanguage.english, .simplifiedChinese] {
                store.setLanguage(language)
                let content = CrewView(store: store, clock: AnimationClock()).environment(\.colorScheme, .light)
                let renderer = ImageRenderer(content: content)
                renderer.scale = 2
                let image = try XCTUnwrap(renderer.cgImage)
                XCTAssertEqual(image.width, 720)
                XCTAssertEqual(image.height, Int(store.size.height * 2))
                let bitmap = NSBitmapImageRep(cgImage: image)
                if scene == "input" {
                    // SwiftUI ImageRenderer can replace an AppKit context-menu overlay
                    // with an opaque yellow placeholder covering the entire worker row.
                    var yellow = 0
                    var sampled = 0
                    for y in stride(from: 4, to: bitmap.pixelsHigh, by: 8) {
                        for x in stride(from: 4, to: bitmap.pixelsWide, by: 8) {
                            let rgb = try XCTUnwrap(bitmap.colorAt(x: x, y: y)?.usingColorSpace(.sRGB))
                            if rgb.redComponent > 0.86, (0.64...0.92).contains(rgb.greenComponent),
                               rgb.blueComponent < 0.22 { yellow += 1 }
                            sampled += 1
                        }
                    }
                    XCTAssertLessThan(yellow * 10, sampled,
                                      "Worker row obscured by a placeholder in \(language.rawValue)")
                }
                let bytes = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
                renders.insert(bytes)
                if export {
                    try bytes.write(to: directory.appendingPathComponent("\(scene)-\(language.rawValue).png"))
                }
            }
            XCTAssertEqual(renders.count, 2, "\(scene) did not redraw after changing language")
        }

        try await compare("unavailable", health: .indexUnavailable)
        try makeThreads()
        try await compare("empty", project: "/nonexistent", health: .ready)
        try await compare("missing-history", health: .historyUnavailable)
        try makeHistory("""
            INSERT INTO thread_turns VALUES ('alpha','t',1,'completed',\(now-100),\(now-90));
            ALTER TABLE thread_items ADD COLUMN item_json TEXT;
            """)
        try await compare("inactive", health: .ready)
        try execute(history, """
            INSERT INTO thread_turns VALUES ('alpha','next',2,'inProgress',\(now-3),NULL);
            INSERT INTO thread_items VALUES ('alpha','next',3,'agentMessage',\(now*1000),NULL,NULL,
              '{"delivery":"async","questions":[{"title":"placeholder"}]}');
            """)
        try await compare("input", health: .ready)
    }
}
